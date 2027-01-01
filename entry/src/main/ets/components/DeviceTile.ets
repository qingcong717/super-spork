@Component
export struct DeviceTile {
  @Prop code: string = '';
  @Prop name: string = '';
  @Prop value: string = '';
  @Prop hint: string = '';
  @Prop accent: string = '#1F8A70';
  @Prop level: number = 0;
  @Prop active: boolean = false;
  @Prop statusText: string = '待机';

  private barWidth(): string {
    const percent: number = Math.max(0, Math.min(100, Math.round(this.level * 100)));
    return `${percent}%`;
  }

  build() {
    Column({ space: 6 }) {
      Row() {
        Text(this.code)
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.active ? '#FFFFFF' : '#6A7871')
          .width(32)
          .height(32)
          .textAlign(TextAlign.Center)
          .backgroundColor(this.active ? this.accent : '#EEF2ED')
          .borderRadius(11)
        Blank()
        Row({ space: 5 }) {
          Circle({ width: 6, height: 6 })
            .fill(this.active ? this.accent : '#C4CEC7')
          Text(this.statusText)
            .fontSize(10)
            .fontColor(this.active ? '#53635D' : '#98A49E')
        }
      }
      .width('100%')

      Text(this.name)
        .fontSize(13)
        .fontColor('#6A7871')
        .width('100%')

      Row({ space: 5 }) {
        Text(this.value)
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor('#10251F')
          .maxLines(1)
        Text(this.hint)
          .fontSize(10)
          .fontColor('#8B9892')
          .maxLines(1)
          .layoutWeight(1)
      }
      .width('100%')
      .alignItems(VerticalAlign.Bottom)

      Stack({ alignContent: Alignment.Start }) {
        Row()
          .width('100%')
          .height(4)
          .backgroundColor('#EDF2ED')
          .borderRadius(2)
        Row()
          .width(this.barWidth())
          .height(4)
          .backgroundColor(this.active ? this.accent : '#C4CEC7')
          .borderRadius(2)
      }
      .width('100%')
      .height(4)
    }
    .width('100%')
    .height(140)
    .padding(14)
    .backgroundColor('#FFFFFF')
    .borderRadius(20)
    .border({ width: 1, color: this.active ? '#DCE7DF' : '#E8EEE8' })
  }
}
