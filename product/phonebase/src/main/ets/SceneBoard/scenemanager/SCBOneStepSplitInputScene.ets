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

import {
  SCBSceneContainerSession,
  SCBScreenProperty,
  SCBSceneSessionManager,
  SCBSystemSceneSession,
  SystemSessionInfo,
} from '@ohos/windowscene';
import sceneSessionManager from '@ohos.sceneSessionManager';
import { SCBDefaultZIndex } from './SCBScreen';

const TAG = 'SCBOneStepSplitInputScene';
const TOUCH_SLOP_VP: number = 12;
const SWIPE_TRIGGER_VP: number = 12;

/**
 * Input-only WindowScene for the collapsed primary scene in one-step split.
 * The component must be placed inside the primary layout stack so its
 * position, size and transform stay aligned with the visible primary scene.
 */
@Component
export struct SCBOneStepSplitInputScene {
  @ObjectLink sceneContainerSession: SCBSceneContainerSession;
  @Link @Watch('onOrientationChanged') screenProperty: SCBScreenProperty;
  onTap?: () => void;

  private systemSessionInfo: SystemSessionInfo = {
    systemType: sceneSessionManager.SessionType.TYPE_PANEL,
    sceneName: TAG,
    sceneZIndex: SCBDefaultZIndex.SYSTEM_SCENE_PANEL,
    isFocusable: false,
    isTouchable: true,
    privacyMode: false,
    hitTestMode: HitTestMode.Default,
    sceneType: sceneSessionManager.SceneType.INPUT_SCENE,
    isOverlayScene: true,
    isRotatable: true,
  };
  private sysSceneSession: SCBSystemSceneSession = SCBSceneSessionManager.getInstance()
    .requestSystemSceneSession(this.systemSessionInfo, undefined, false, this.screenProperty.screenId);
  private sysSceneSessionReleased: boolean = false;
  private touchStartX: number = 0;
  private touchStartY: number = 0;
  private isTouchTracking: boolean = false;

  private getPrimaryWidthVp(): number {
    return this.sceneContainerSession.primarySession?.currRect.width.getVp() ?? 0;
  }

  private getPrimaryHeightVp(): number {
    return this.sceneContainerSession.primarySession?.currRect.height.getVp() ?? 0;
  }

  private getResponseRegion(onWindow: boolean): Rectangle[] {
    const widthVp = this.getPrimaryWidthVp();
    const heightVp = this.getPrimaryHeightVp();
    const region: Rectangle = {
      x: 0,
      y: 0,
      width: onWindow ? vp2px(widthVp) : widthVp,
      height: onWindow ? vp2px(heightVp) : heightVp,
    };
    return [region];
  }

  private syncInputSceneLayout(): void {
    const primarySession = this.sceneContainerSession.primarySession;
    if (!primarySession) {
      return;
    }
    this.sysSceneSession.updateRectInPx(0, 0,
      primarySession.currRect.width.getPx(), primarySession.currRect.height.getPx());
  }

  onOrientationChanged(): void {
    this.syncInputSceneLayout();
  }

  private resetTouchTracking(): void {
    this.touchStartX = 0;
    this.touchStartY = 0;
    this.isTouchTracking = false;
  }

  private handleTouch = (event: TouchEvent): void => {
    if (event.type === TouchType.Cancel) {
      this.resetTouchTracking();
      return;
    }
    const touch = event.changedTouches?.[0] ?? event.touches?.[0];
    if (!touch) {
      return;
    }
    if (event.type === TouchType.Down) {
      this.touchStartX = touch.displayX;
      this.touchStartY = touch.displayY;
      this.isTouchTracking = true;
      return;
    }
    if (event.type !== TouchType.Up || !this.isTouchTracking) {
      return;
    }

    const deltaX = touch.displayX - this.touchStartX;
    const deltaY = touch.displayY - this.touchStartY;
    const tapSlopPx = vp2px(TOUCH_SLOP_VP);
    const swipeTriggerPx = vp2px(SWIPE_TRIGGER_VP);
    const isClick = Math.abs(deltaX) <= tapSlopPx && Math.abs(deltaY) <= tapSlopPx;
    const isSwipeUp = deltaY <= -swipeTriggerPx && Math.abs(deltaY) > Math.abs(deltaX);
    const shouldExpand = isClick || isSwipeUp;

    this.resetTouchTracking();
    if (shouldExpand && this.sceneContainerSession.isOneStepSplit()) {
      this.onTap?.();
    }
  };

  aboutToDisappear(): void {
    if (this.sysSceneSessionReleased) {
      return;
    }
    this.sysSceneSessionReleased = true;
    SCBSceneSessionManager.getInstance().requestSystemSceneSessionDestruction(
      this.sysSceneSession, this.screenProperty.screenId);
  }

  build() {
      WindowScene(this.sysSceneSession.session.persistentId) {
        Stack({ alignContent: Alignment.TopStart }) {
          Column()
            .width('100%')
            .height('100%')
            .backgroundColor(Color.Transparent)
        }
        .width('100%')
        .height('100%')
        .responseRegion(this.getResponseRegion(false))
        .hitTestBehavior(HitTestMode.Block)
        .onTouch(this.handleTouch)
      }
      .id(`session${this.sysSceneSession.session.persistentId}`)
      .width('100%')
      .height('100%')
      .responseRegion(this.getResponseRegion(true))
      .hitTestBehavior(HitTestMode.None)
    }
}
