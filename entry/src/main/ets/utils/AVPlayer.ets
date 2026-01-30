import { media } from "@kit.MediaKit"
import { resourceManager } from "@kit.LocalizationKit"
import { common } from "@kit.AbilityKit"

export enum AVPlayerState {
  IDLE = 'idle',
  INITIALIZED = 'initialized',
  PREPARED = 'prepared',
  PLAYING = 'playing',
  PAUSED = 'paused',
  COMPLETED = 'completed',
  STOPPED = 'stopped',
  RELEASED = 'released'
}

export default class MediaPlayer{
  static instance:MediaPlayer
  public context?:common.UIAbilityContext
  public avPlayer?:media.AVPlayer
  public state:string = ''
  private callbackMap: Record<string, object | null> = {}
  // 通过onCallback方法用于动态为callbackMap集合添加事件回调方法
  // 这些方法会根据实际需求手动添加，用于avPlayer播放状态监听的事件触发
  public onCallback(event:string,callback:Function):void{
    this.callbackMap[event] = callback
  }
  // 设置播放状态监听
  setAVPlayerListener(){
    // 在AVPlayer中，有两个必要事件分别是stateChange和error，这两个必须要设置监听
    this.avPlayer?.on('stateChange',async (state: string, reason:
      media.StateChangeReason) => {
      this.state = state
      switch (state){
        case 'idle':  // 闲置时
          console.info('idle')
          this.callbackMap = {}  // 闲置时清空动态设置状态监听回调
          break
        case 'initialized':   // 初始化
          console.info('initialized')
          try {
            await this.avPlayer?.prepare();
          } catch (error) {
            console.error('media prepared fail' + error)
          }
          break
        case 'prepared':
          console.info('prepared')
          // 判断在事件回调集合中是否添加了prepared事件的回调，如果有就执行
          // 后续的状态转换判断中都可以通过该方式来设置是否有回调需要执行
          if(this.callbackMap[AVPlayerState.PREPARED]){
            let callbackPre:Function =
              this.callbackMap[AVPlayerState.PREPARED] as Function
            callbackPre()
            // 由于是动态设置，我们可以在每次调用完毕之后，将回调从集合中清除
            this.callbackMap[AVPlayerState.PREPARED] = null
          }
          break
        case 'playing':
          console.log('playing')
          break
        case 'paused':
          console.log('paused')
          break
        case 'completed':
          console.log('completed')
          break
        case 'stopped':
          console.log('stopped')
          break
        case 'released':
          console.log('released')
          break
        case 'error':
          console.log('error')
          break
        default :
          console.info('unknown状态')
          break
      }
    })
    this.avPlayer?.on('error', (err) => {
      this.avPlayer?.reset().catch(() => {
        console.log('媒体重置失败')
      });
      // 这里可以调用reset重置，可以调用调用release释放资源
    });
    // 除了两个必要事件外，我们通常还是设置seekDone事件的监听，实现进度跳转
    // 该事件会在我们在AVPlayer中调用seek方法（跳转方法）时触发
    this.avPlayer?.on('seekDone', (seekDoneTime) => {
      // seekDone事件回调中会获取用户请求的time位（跳转到的时间）
      // 注意：在调用seek方法实现跳转时，由于seek方法需要设置一个叫做SeekMode的参数，会造成实际跳转位置与用户设置产生偏差
      // 如果需要获取准确时间，还需要在AVPlayer中调用currentTime
      console.log(`AVPlayer seek succeeded, seek time is
${seekDoneTime}`);
    });
  }
  // 声明loadFromRawFile方法的用于设置AVPlayer的播放资源，参数fileName是需要播放的资源文件名
  async loadFromRawFile(fileName:string){
    if(!this.avPlayer){
      return
    }
    if(this.state !== AVPlayerState.IDLE){
      await this.avPlayer.reset()
    }
    try{
      // 这里我们采用音视频文件资源描述的方式设置播放资源
      // 这是一种特殊资源的播放方式，使用场景：应用中的音频资源被连续存储在同一个文件中，需要根据偏移量和长度进行播放。
      const fileDescriptor:resourceManager.RawFileDescriptor |
      undefined = await
      this.context?.resourceManager.getRawFd(fileName)
      // getRawFd方法用于获取放置在resource/rawfile下文件的描述符
      if (fileDescriptor) {
        // 将获取到的文件描述符信息转换成音视频文件资源描述AVFileDescriptor
        let avFileDescriptor: media.AVFileDescriptor = {
          fd: fileDescriptor.fd,
          offset: fileDescriptor.offset,
          length: fileDescriptor.length
        };
        // 通过avPlayer中的fdSrc来设置AVFileDescriptor
        this!.avPlayer!.fdSrc = avFileDescriptor;
      } else {
        console.error('load from raw file failed: fileName = ' +
          fileName);
      }
    }catch (error) {
      console.error('resourceManager getRawFd error: ' +
      JSON.stringify(error));
    }
  }
  // 声明init初始化方法，创建AVPlayer并开启监听
  public async init():Promise<media.AVPlayer | undefined>{
    try {
      this.avPlayer = await media.createAVPlayer()
      this.setAVPlayerListener()
      return this.avPlayer
    } catch (error) {
      return undefined
    }
  }
  // 单例模式
  public static getInstance():MediaPlayer{
    // 注意：在类的内部访问自己的静态字段时不能使用this，因为this指向的当前类的实例，而实例对象中是无法调静态字段的
    if(!MediaPlayer.instance){
      MediaPlayer.instance = new MediaPlayer()
    }
    return MediaPlayer.instance
  }
}
