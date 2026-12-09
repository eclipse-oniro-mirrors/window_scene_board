/*
 * Copyright (c) 2026 Hunan OpenValley Digital Industry Development Co., Ltd.
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 */

import { SCBScreenProperty } from '@ohos/windowscene';

const DELETE_GREY_COLOR: string = '#808080';
const DELETE_RED_COLOR: string = '#E84040';
const DELETE_ICON_COLOR: string = '#FFFFFFFF';
const DELETE_SIZE_VP: number = 72;
const DELETE_BOTTOM_MARGIN_VP: number = 100;

@Component
export struct SCBFloatDropToDeleteView {
  @Link screenProperty: SCBScreenProperty;
  @StorageLink('floatingDeleteVisible') isVisible: boolean = false;
  @StorageLink('floatingDeleteActive') isActive: boolean = false;
  @StorageLink('floatingDeleteScreenId') activeScreenId: number = -1;

  private isCurrentScreen(): boolean {
    return this.activeScreenId === this.screenProperty.screenId;
  }

  @Builder
  deleteIconBuilder() {
    if (this.isActive) {
      Stack({ alignContent: Alignment.Bottom }) {
        Image($r('app.media.ic_floating_delete_bucket_body'))
          .width(24)
          .height(19)
          .fillColor(DELETE_ICON_COLOR)
        Image($r('app.media.ic_floating_delete_bucket_lid'))
          .width(24)
          .height(8)
          .fillColor(DELETE_ICON_COLOR)
          .rotate({ angle: -25, centerX: '70%', centerY: '100%' })
          .translate({ x: 4, y: -8 })
      }
      .width(32)
      .height(32)
    } else {
      Image($r('app.media.ic_floating_delete_bucket'))
        .width(24)
        .height(25)
        .fillColor(DELETE_ICON_COLOR)
    }
  }

  build() {
    if (this.isVisible && this.isCurrentScreen()) {
      Stack({ alignContent: Alignment.Center }) {
        this.deleteIconBuilder()
      }
      .width(DELETE_SIZE_VP)
      .height(DELETE_SIZE_VP)
      .position({
        x: (px2vp(this.screenProperty.width) - DELETE_SIZE_VP) / 2,
        y: px2vp(this.screenProperty.height) - DELETE_BOTTOM_MARGIN_VP - DELETE_SIZE_VP / 2
      })
      .borderRadius(DELETE_SIZE_VP / 2)
      .backgroundColor(this.isActive ? DELETE_RED_COLOR : DELETE_GREY_COLOR)
      .shadow({ radius: 12, color: '#55000000', offsetY: 4, offsetX: 0 })
      .hitTestBehavior(HitTestMode.None)
      .zIndex(2000)
    }
  }
}
