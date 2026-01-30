import { avSession } from '@kit.AVSessionKit';
import MediaData from '../model/MediaData';
import ProviderManager from '../viewmodel/ProviderManager';

@Entry
@Component
struct Index {

  // @StorageLink('CurrentLoopMode') currentLoopMode: avSession.LoopMode.LOOP_MODE_SEQUENCE = 0;
  @StorageLink('IsPlaying') isPlaying: boolean = false;
  @StorageLink('isFavorMap') isFavorMap: Map<number, boolean> | null = null;
  @StorageLink('CurrentPlayItem') currentPlayItem: avSession.AVQueueItem | null = null;
  // @StorageLink('CurrentAVMetadata') currentAVMetadata: avSession.AVMetadata | null = null;
  // @StorageLink('CurrentImage') currentImage: PixelMap | null = null;
  @StorageLink('CurrentMode') currentMode:number | null = null
  @State isProgressSliding: Boolean = false;
  private ProviderManager: ProviderManager | undefined = undefined;
  private sliderTimer?: number;

  async aboutToAppear() {
    this.ProviderManager = await ProviderManager.getInstance();
    this.ProviderManager.init()
  }

  build() {
    Flex({ direction: FlexDirection.Column, justifyContent: FlexAlign.Start, alignItems: ItemAlign.Center }) {
      Flex({ direction: FlexDirection.Row, justifyContent: FlexAlign.Start, alignItems: ItemAlign.Center }) {
        Flex({ direction: FlexDirection.Column, justifyContent: FlexAlign.Start, alignItems: ItemAlign.Center }) {
          Row() {
            Image($r('app.media.ic_down'))
              .width('12vp')
              .height('24vp')
          }
          .width('100%')
          .height('24vp')
          .margin({ top: '44vp' })
          .justifyContent(FlexAlign.Start)
          .alignItems(VerticalAlign.Bottom)

          // Image(this.currentImage ? this.currentImage : '')
          //   .width('100%')
          //   .margin({ top: '32vp' })
          //   .id('CurrentImage')

          Row() {
            Text(this.currentPlayItem?.description?.title ? this.currentPlayItem?.description?.title : 'No title')
              .width('100%')
              .fontSize('22vp')
              .fontColor('#556b98')
              .fontWeight(FontWeight.Bold)
              .id('Title')
          }
          .height('24vp')
          .alignItems(VerticalAlign.Bottom)

          Text(this.currentPlayItem?.description?.artist ? this.currentPlayItem?.description?.artist : 'No artist')
            .width('100%')
            .height('19vp')
            .margin({ top: '12vp'})
            .fontSize('14fp')
            .fontColor('#556b98')
            .id('Artist')

          Blank()

          Flex({
            direction: FlexDirection.Row,
            alignItems: ItemAlign.Start,
            alignContent: FlexAlign.Center,
            justifyContent: FlexAlign.Center
          }) {
            Slider({
              value: 0,
              min: 0,
              max: 10,
              style: SliderStyle.OutSet
            })
              .trackThickness('4vp')
              .blockColor(Color.White)
              .trackColor('$1a000000')
              .selectedColor('#0a59f7')
              .showSteps(false)
              .showTips(false)
              .onChange((value: number, mode: SliderChangeMode) => {

              })
              .onTouch((event: TouchEvent) => {

                if (event.type === TouchType.Up) {
                  this.sliderTimer = setTimeout(() => {
                    this.isProgressSliding = false;
                  }, );
                } else {
                  clearTimeout(this.sliderTimer);
                  this.isProgressSliding = true;
                }
              })
          }
          .height('40vp')

          Flex({
            direction: FlexDirection.Row,
            alignItems: ItemAlign.Center,
            alignContent: FlexAlign.Center,
            justifyContent: FlexAlign.SpaceBetween
          }) {
            Button({ stateEffect: true }) {
              Image(this.isFavorMap?.get(this.currentPlayItem?.itemId) ? $r('app.media.ic_public_favor_filled') :
                $r('app.media.ic_public_favor'))
            }
            .width('30vp')
            .aspectRatio(1)
            .backgroundColor(Color.Transparent)
            .id('Favorite')
            .onClick(async () => {
              await this.ProviderManager?.toggleFavorite();
            })

            Button({ stateEffect: true }) {
              Image($r('app.media.ic_previous'))
            }
            .width('30vp')
            .aspectRatio(1)
            .backgroundColor(Color.Transparent)
            .id('Previous')
            .onClick(async () => {
              await this.ProviderManager?.previous();
            })

            Button({ stateEffect: true }) {
              Image(this.isPlaying ? $r('app.media.ic_pause') : $r('app.media.ic_play'))
            }
            .height('56vp')
            .aspectRatio(1)
            .backgroundColor(Color.Transparent)
            .id('PlayOrPause')
            .onClick(async () => {
              await this.ProviderManager?.LocalPauseOrPlay()
            })

            Button({ stateEffect: true }) {
              Image($r('app.media.ic_next'))
            }
            .width('30vp')
            .aspectRatio(1)
            .backgroundColor(Color.Transparent)
            .id('Next')
            .onClick(async () => {
              this.ProviderManager?.next();
            })

            Button({ stateEffect: true }) {
              Image(MediaData.loopModeList[this.currentMode as number])
            }
            .width('30vp')
            .aspectRatio(1)
            .backgroundColor(Color.Transparent)
            .id('LoopMode')
            .onClick(async () => {
              this.ProviderManager?.loopMode();
            })
          }
          .width('100%')
          .height('56vp')
          .margin({
            left: '36vp',
            right: '36vp',
            top: '24vp',
            bottom:'64vp'
          })
        }
        .height('100%')
        .width('100%')
      }
      .margin({
        left: '24vp',
        right: '24vp'
      })
    }
    .width('100%')
    .height('100%')
    .backgroundImage($r('app.media.ic_background'))
    .backgroundImageSize(ImageSize.Cover)
  }
}
