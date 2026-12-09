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

import { SCBFloatingParam } from '@ohos/windowscene';
import { MultiWindowConstants } from './constants/MultiWindowConstants';

@Component
export struct SCBFloatDropToFullView {
  @ObjectLink floatingParam: SCBFloatingParam;

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      if (this.floatingParam.isInFullHotspot) {
        Column()
          .width('100%')
          .height('100%')
          .backdropBlur(MultiWindowConstants.FLOAT_DROP_TO_FULL_BLUR_RADIUS, undefined,
            { disableSystemAdaptation: true })

        Stack() {
          Column()
            .width('100%')
            .height('100%')
            .backgroundColor(MultiWindowConstants.FLOAT_DROP_TO_FULL_MASK_COLOR)
            .borderRadius(MultiWindowConstants.FLOAT_DROP_TO_FULL_BORDER_RADIUS)
            .border({
              width: 3,
              color: MultiWindowConstants.FLOAT_DROP_TO_FULL_BORDER_COLOR
            })
        }
        .width('100%')
        .height('100%')
        .padding({
          top: MultiWindowConstants.FLOAT_DROP_TO_FULL_INSET_VP,
          bottom: MultiWindowConstants.FLOAT_DROP_TO_FULL_INSET_VP,
          left: MultiWindowConstants.FLOAT_DROP_TO_FULL_INSET_VP,
          right: MultiWindowConstants.FLOAT_DROP_TO_FULL_INSET_VP
        })
      }
    }
    .width('100%')
    .height('100%')
    .hitTestBehavior(HitTestMode.None)
  }
}
