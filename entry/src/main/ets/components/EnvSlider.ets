@Component
export struct EnvSlider {
  @Prop label: string = '';
  @Prop value: number = 0;
  @Prop unit: string = '';
  @Prop minValue: number = 0;
  @Prop maxValue: number = 100;
  @Prop stepValue: number = 1;
  @Prop accent: string = '#1F8A70';
  onValueChange: (value: number) => void = (value: number) => {
  };
  onValueCommitted: (value: number) => void = (value: number) => {
  };

  build() {
    Column({ space: 2 }) {
      Row() {
        Text(this.label)
          .fontSize(14)
          .fontColor('#53635D')
          .fontWeight(FontWeight.Medium)
        Blank()
        Text(`${Math.round(this.value)}${this.unit}`)
          .fontSize(23)
          .fontWeight(FontWeight.Bold)
          .fontColor('#10251F')
      }
      .width('100%')
      .alignItems(VerticalAlign.Bottom)

      Slider({
        value: this.value,
        min: this.minValue,
        max: this.maxValue,
        step: this.stepValue,
        style: SliderStyle.OutSet
      })
        .width('100%')
        .blockColor('#FFFFFF')
        .trackColor('#E7ECE6')
        .selectedColor(this.accent)
        .trackThickness(8)
        .blockSize({ width: 20, height: 20 })
        .onChange((value: number, mode: SliderChangeMode) => {
          const rounded: number = Math.round(value);
          this.onValueChange(rounded);
          if (mode === SliderChangeMode.End || mode === SliderChangeMode.Click) {
            this.onValueCommitted(rounded);
          }
        })

      Row() {
        Text(`${this.minValue}${this.unit}`)
          .fontSize(11)
          .fontColor('#98A49E')
        Blank()
        Text(`${this.maxValue}${this.unit}`)
          .fontSize(11)
          .fontColor('#98A49E')
      }
      .width('100%')
    }
    .width('100%')
  }
}
