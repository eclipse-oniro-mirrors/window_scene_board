/**
 * Copyright (c) 2024 Huawei Device Co., Ltd.
 * Licensed under the Apache License, Version 2.0 (the 'License');
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an 'AS IS' BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */
import { GestureCallbackBase, GestureCallbackType } from '../common/GestureCallback';

export interface HomeIdleCallback extends GestureCallbackBase {
  gestureStart: () => void;
  enterHomeIdle: () => void;
  update: GestureCallbackType;
  onEnterOverView: () => void;
  /** 桌面 HomeIdle 短上滑：返回 true 表示浮窗已消费 */
  onSwipeUpAtHome?: () => boolean;
}

export interface EmergencyHomeIdleCallback extends GestureCallbackBase {
  enterHomeIdle: GestureCallbackType;
}

export interface OverViewFollowingFromHomeCallback extends GestureCallbackBase {
  enterHomeIdle: () => void;
  update: GestureCallbackType;
  enterRecentIdle: (offsetX: number, offsetY: number, isFromNavigationCallback: boolean) => void;
  enterQuickSwitchIdle: GestureCallbackType;
  onExitOverView: () => void;
}

export interface OutdoorIdleCallback extends GestureCallbackBase {
  enterHomeIdle: GestureCallbackType;
}