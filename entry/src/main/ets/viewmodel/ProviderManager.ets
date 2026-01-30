import { media } from "@kit.MediaKit"
import { avSession } from "@kit.AVSessionKit"
import wantAgent from "@ohos.app.ability.wantAgent"
import { backgroundTaskManager } from "@kit.BackgroundTasksKit"
import MediaPlayer, { AVPlayerState } from "../utils/AVPlayer"
import MediaData from "../model/MediaData"

export default class ProviderManager{
  private constants = new MediaData()
  private session?:avSession.AVSession
  private currentTime: number = 0;
  private currentState:avSession.AVPlaybackState = {
    state:avSession.PlaybackState.PLAYBACK_STATE_PAUSE
  }
  private avMetadataList: Array<avSession.AVMetadata> =
    [this.constants.avMetadataFirst, this.constants.avMetadataSecond, this.constants.avMetadataThird];
  private currentMode:SubscribedAbstractProperty<number> = AppStorage.setAndLink('CurrentMode',0)
  private isFavoriteMap:SubscribedAbstractProperty<Map<number, boolean>> = AppStorage.setAndLink<Map<number, boolean>>('isFavorMap', new Map());
  private static provider:ProviderManager | undefined
  private avPlayer:media.AVPlayer | undefined
  private isPlayLink: SubscribedAbstractProperty<boolean>=AppStorage.setAndLink('IsPlaying', false)
  private currentPlayItemLink: SubscribedAbstractProperty<avSession.AVQueueItem> =
    AppStorage.setAndLink<avSession.AVQueueItem>('CurrentPlayItem', {} as avSession.AVQueueItem);
  private queueItems: Array<avSession.AVQueueItem> =
    [this.constants.queueItemFirst, this.constants.queueItemSecond, this.constants.queueItemThird];
  map: Map<string, boolean> = new Map()


  static async getInstance(){
    if(!ProviderManager.provider) ProviderManager.provider = new ProviderManager()
    return ProviderManager.provider
  }

  async init():Promise<void>{
    this.avPlayer = await MediaPlayer.getInstance().init()
    MediaPlayer.getInstance().loadFromRawFile('test_44100_2.wav')
    let map: Map<number, boolean> = new Map()
    map.set(this.queueItems[0].itemId,false)
    map.set(this.queueItems[1].itemId,false)
    map.set(this.queueItems[2].itemId,false)
    this.isFavoriteMap.set(map)
    this.currentPlayItemLink.set(this.queueItems[0])
    this.createAvSession()
  }

  async LocalPauseOrPlay():Promise<void>{
    if(!this.avPlayer) return
    if(this.avPlayer.state === AVPlayerState.PLAYING){
      await this.avPlayer.pause()
      this.isPlayLink?.set(false)
    }
    else if(this.avPlayer.state === AVPlayerState.PAUSED){
      await this.avPlayer.prepare()
      await this.avPlayer.play()
      this.isPlayLink?.set(true)
    }
    else{
      await this.avPlayer.play()
      this.isPlayLink?.set(true)
    }
  }

  async previous(): Promise<void> {
    let previousId: number = this.currentPlayItemLink!.get().itemId - 1;
    previousId = previousId < 0 ? previousId + this.queueItems!.length : previousId;
    this.currentPlayItemLink?.set(this.queueItems[previousId])
    MediaPlayer.getInstance().loadFromRawFile('test_44100_2.wav')
    MediaPlayer.getInstance().onCallback('prepared',() => {
      this.LocalPauseOrPlay()
    })
  }

  async next(): Promise<void> {
    let nextId: number = this.currentPlayItemLink!.get().itemId + 1;
    nextId = this.queueItems!.length > nextId ? nextId : 0;
    this.currentPlayItemLink?.set(this.queueItems[nextId])
    MediaPlayer.getInstance().loadFromRawFile('test_44100_2.wav')
    MediaPlayer.getInstance().onCallback('prepared',() => {
      this.LocalPauseOrPlay()
    })
  }

  async toggleFavorite():Promise<void>{
    //  点赞的布尔值反复的取反
    this.isFavoriteMap.get().set(
      this.currentPlayItemLink.get().itemId,!(this.isFavoriteMap.get().get(this.currentPlayItemLink.get().itemId) as boolean))
  }
  async loopMode():Promise<void>{
    let currentmode = this.currentMode.get()
    this.currentMode.set((currentmode + 1) % 3)
  }

  async createAvSession():Promise<boolean>{
    let res = true
    if(this.session) return res
    this.session = await avSession.createAVSession(MediaPlayer.instance.context!,'AvSession','audio')
    this.RegisterSessionListener()
    await this.session.activate().catch((err:BusinessError<string>) => {
      if(err) res = false
    })
    return res
  }

  async RegisterSessionListener():Promise<void>{
    //播放的监听
    this.session?.on('play',async() => {
      this.avPlayer?.play()
      this.isPlayLink.set(true)
      this.currentState = {
        state:avSession.PlaybackState.PLAYBACK_STATE_PLAY,
        position:{
          elapsedTime:this.currentTime,
          updateTime:new Date().getTime()
        }
      }
      this.session?.setAVPlaybackState(this.currentState)
    })

    //暂停的监听
    this.session?.on('pause',async () => {
      this.avPlayer?.pause()
      this.isPlayLink.set(false)
      this.currentState = {
        state:avSession.PlaybackState.PLAYBACK_STATE_PAUSE,
        position:{
          elapsedTime:this.currentTime,
          updateTime:new Date().getTime()
        }
      }
      this.session?.setAVPlaybackState(this.currentState)
    })

    //停止的监听
    this.session?.on('stop',async () => {
      this.avPlayer?.stop()
      this.isPlayLink.set(false)
      this.currentState.state = avSession.PlaybackState.PLAYBACK_STATE_STOP
      this.session?.setAVPlaybackState(this.currentState)
    })
    //切歌的监听  下一首
    this.session?.on('playNext',async () => {
      let nextId: number = this.currentPlayItemLink!.get().itemId + 1;
      nextId = this.queueItems!.length > nextId ? nextId : 0;
      this.currentPlayItemLink?.set(this.queueItems[nextId])
      this.setAVMetadataToController(nextId)
      MediaPlayer.getInstance().loadFromRawFile('test_44100_2.wav')
      MediaPlayer.getInstance().onCallback('prepared',async () => {
        await this.LocalPauseOrPlay()
        this.currentState = {
          state: this.isPlayLink!.get() ? avSession.PlaybackState.PLAYBACK_STATE_PLAY :
            avSession.PlaybackState.PLAYBACK_STATE_PAUSE,
          position: {
            elapsedTime: this.currentTime,
            updateTime: new Date().getTime()
          }
        }
        this.session?.setAVPlaybackState(this.currentState)
      })
    })

    //上一首
    this.session?.on('playPrevious',async () => {
      let previousId: number = this.currentPlayItemLink!.get().itemId - 1;
      previousId = previousId < 0 ? previousId + this.queueItems!.length : previousId;
      this.currentPlayItemLink?.set(this.queueItems[previousId])
      this.setAVMetadataToController(previousId)
      MediaPlayer.getInstance().loadFromRawFile('test_44100_2.wav')
      MediaPlayer.getInstance().onCallback('prepared',async () => {
        await this.LocalPauseOrPlay()
        this.currentState = {
          state: this.isPlayLink!.get() ? avSession.PlaybackState.PLAYBACK_STATE_PLAY :
            avSession.PlaybackState.PLAYBACK_STATE_PAUSE,
          position: {
            elapsedTime: this.currentTime,
            updateTime: new Date().getTime()
          }
        }
        this.session?.setAVPlaybackState(this.currentState)
      })
    })
  }
  //开始播放
  async play():Promise<void>{
    await this.LocalPauseOrPlay()
    this.currentState = {
      state: this.isPlayLink!.get() ? avSession.PlaybackState.PLAYBACK_STATE_PLAY :
        avSession.PlaybackState.PLAYBACK_STATE_PAUSE,
      position: {
        elapsedTime: this.currentTime,
        updateTime: new Date().getTime()
      }
    }
    await this.session?.setAVPlaybackState(this.currentState);
  }
  //暂停播放
  async pause():Promise<void>{
    await this.LocalPauseOrPlay()
    this.currentState = {
      state: this.isPlayLink!.get() ? avSession.PlaybackState.PLAYBACK_STATE_PLAY :
        avSession.PlaybackState.PLAYBACK_STATE_PAUSE,
      position: {
        elapsedTime: this.currentTime,
        updateTime: new Date().getTime()
      }
    }
    await this.session?.setAVPlaybackState(this.currentState);
  }

  async setAVMetadataToController(itemId:number):Promise<void>{
    let avMetadata:avSession.AVMetadata = this.constants.avMetadataList[itemId]
    await this.session?.setAVMetadata(avMetadata)
  }

  //开启长时任务
  async startContinuousTask():Promise<void>{
    let wantAgentInfo:wantAgent.WantAgentInfo = {
      wants : [
        {
          bundleName:'com.example.video',
          abilityName:'EntryAbility'
        }
      ],
      actionType:wantAgent.OperationType.START_ABILITY,
      requestCode:0,
      actionFlags:[wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
    }
    let temp =await wantAgent.getWantAgent(wantAgentInfo)
    this.session?.setLaunchAbility(temp);
    await backgroundTaskManager.startBackgroundRunning(MediaPlayer.instance.context,
      backgroundTaskManager.BackgroundMode.AUDIO_PLAYBACK, temp);
  }
  async stopContinuousTask(): Promise<boolean> {

    return new Promise((resolve) => {
      backgroundTaskManager.stopBackgroundRunning(MediaPlayer.instance.context, (err, _) => {
        if (err) {
          resolve(false);
        } else {
          resolve(true);
        }
      });
    });
  }
}