/*
 * Copyright (c) Huawei Device Co., Ltd. 2024-2025. All rights reserved.
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */
import { ViewArea } from '@ohos/frameworkwrapper';

export class ViewControllerUtils {
  /**
   * 以组件的全局位置为矩形原点，将区域字段转为数值。
   *
   * @param area ArkUI 提供的组件区域。
   * @returns 转换后的视图区域，转换过程不换算单位。
   */
  static convertArea(area: Area): ViewArea {
    return {
      left: Number(area.globalPosition.x),
      top: Number(area.globalPosition.y),
      width: Number(area.width),
      height: Number(area.height)
    };
  }
}