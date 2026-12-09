/*
 * Copyright (c) 2026 Hunan OpenValley Digital Industry Development Co., Ltd.
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *  http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

import { SCBOneStepViewModel } from './SCBOneStepViewModel';
import { MultiWindowConstants } from './constants/MultiWindowConstants';

@Component
export struct SCBOneStepView {
  @ObjectLink viewModel: SCBOneStepViewModel;

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      if (this.viewModel.isOneStepActive || this.viewModel.isMiniFloatBgFading) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(`rgba(0, 0, 0, ${this.viewModel.bgOpacity})`)
      }

      if (this.viewModel.isOneStepActive && this.viewModel.miniFloatPreview.isVisible) {
        Column()
          .width(this.viewModel.miniFloatPreview.width)
          .height(this.viewModel.miniFloatPreview.height)
          .position({
            x: this.viewModel.miniFloatPreview.posX,
            y: this.viewModel.miniFloatPreview.posY
          })
          .backgroundColor(MultiWindowConstants.MINI_FLOAT_PREVIEW_BG_COLOR)
          .borderRadius(this.viewModel.miniFloatPreview.borderRadius)
          .clip(true)
          .border({
            width: 3,
            color: MultiWindowConstants.MINI_FLOAT_PREVIEW_BORDER_COLOR
          })
          .shadow({
            radius: 12,
            color: 'rgba(0, 0, 0, 0.25)',
            offsetX: 0,
            offsetY: 4
          })
      }

      if (this.viewModel.isOneStepActive && this.viewModel.isSupportSplitMode &&
        this.viewModel.splitPreview.isVisible && !this.viewModel.miniFloatPreview.isVisible) {
        Column()
          .width(this.viewModel.splitPreview.width)
          .height(this.viewModel.splitPreview.height)
          .position({
            x: this.viewModel.splitPreview.posX,
            y: this.viewModel.splitPreview.posY
          })
          .opacity(this.viewModel.splitPreview.opacity)
          .backgroundColor(MultiWindowConstants.ONE_STEP_SPLIT_PREVIEW_BG_COLOR)
          .borderRadius(this.viewModel.splitPreview.borderRadius)
          .clip(true)
          .border({
            width: 3,
            color: MultiWindowConstants.ONE_STEP_SPLIT_PREVIEW_BORDER_COLOR
          })
          .shadow({
            radius: 12,
            color: 'rgba(0, 0, 0, 0.25)',
            offsetX: 0,
            offsetY: 4
          })
      }

      if (this.viewModel.isOneStepActive && this.viewModel.isSupportSplitMode &&
        this.viewModel.splitModel.isIconVisible && !this.viewModel.miniFloatPreview.isVisible &&
        !this.viewModel.splitPreview.isInHotArea) {
        Column({ space: 6 }) {
          Image($r('app.media.ic_muti_window_split_window'))
            .width(MultiWindowConstants.ONE_STEP_ICON_SIZE)
            .height(MultiWindowConstants.ONE_STEP_ICON_SIZE)
            .objectFit(ImageFit.Contain)
          Text('松手进分屏')
            .fontSize(12)
            .fontColor(Color.White)
            .opacity(0.9)
        }
        .width(this.viewModel.splitHotRect.right - this.viewModel.splitHotRect.left)
        .height(this.viewModel.splitHotRect.bottom - this.viewModel.splitHotRect.top)
        .alignItems(HorizontalAlign.Center)
        .justifyContent(FlexAlign.Center)
        .position({
          x: this.viewModel.splitHotRect.left,
          y: this.viewModel.splitHotRect.top
        })
        .padding(12)
        .backgroundColor(this.viewModel.splitModel.isHitHotArea ? 'rgba(255, 255, 255, 0.32)' :
          'rgba(255, 255, 255, 0.18)')
        .borderRadius(16)
        .border({
          width: this.viewModel.splitModel.isHitHotArea ? 2 : 1,
          color: this.viewModel.splitModel.isHitHotArea ? '#FFFFFFFF' : '#99FFFFFF'
        })
        .hitTestBehavior(HitTestMode.None)
      }

      if (this.viewModel.isOneStepActive && this.viewModel.isSupportFloatingMode &&
        this.viewModel.floatingModel.isIconVisible && !this.viewModel.miniFloatPreview.isVisible &&
        !this.viewModel.splitPreview.isInHotArea) {
        Column({ space: 6 }) {
          Image($r('app.media.ic_muti_window_floating_window'))
            .width(MultiWindowConstants.ONE_STEP_ICON_SIZE)
            .height(MultiWindowConstants.ONE_STEP_ICON_SIZE)
            .objectFit(ImageFit.Contain)
          Text('松手开小窗')
            .fontSize(12)
            .fontColor(Color.White)
            .opacity(0.9)
        }
        .width(this.viewModel.floatingHotRect.right - this.viewModel.floatingHotRect.left)
        .height(this.viewModel.floatingHotRect.bottom - this.viewModel.floatingHotRect.top)
        .alignItems(HorizontalAlign.Center)
        .justifyContent(FlexAlign.Center)
        .position({
          x: this.viewModel.floatingHotRect.left,
          y: this.viewModel.floatingHotRect.top
        })
        .padding(12)
        .backgroundColor(this.viewModel.floatingModel.isHitHotArea ? 'rgba(255, 255, 255, 0.32)' :
          'rgba(255, 255, 255, 0.18)')
        .borderRadius(16)
        .border({
          width: this.viewModel.floatingModel.isHitHotArea ? 2 : 1,
          color: this.viewModel.floatingModel.isHitHotArea ? '#FFFFFFFF' : '#99FFFFFF'
        })
        .hitTestBehavior(HitTestMode.None)
      }
    }
    .width('100%')
    .height('100%')
    .hitTestBehavior(HitTestMode.None)
    .zIndex(100000)
  }
}
