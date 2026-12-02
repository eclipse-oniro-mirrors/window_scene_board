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

import { CommonConstants, StyleConstants, vibratorMgr } from '@ohos/launchercommon';
import { LogDomain, LogHelper, } from '@ohos/basicutils';
import {
  GestureNavigationState,
  SCBDividerParam,
  SCBGestureAction,
  SCBGestureActionId,
  SCBGestureRecord,
  SCBSceneContainerSession,
  SCBSceneMode,
  SCBSceneSession,
  SCBSceneSessionManager,
  SCBScreenProperty,
  SCBSystemSceneSession,
  SceneParam,
  SystemSessionInfo,
  windowMgr,
} from '@ohos/windowscene';
import { SCBDefaultZIndex } from './SCBScreen';
import sceneSessionManager from '@ohos.sceneSessionManager';
import pointer from '@ohos.multimodalInput.pointer';
import { SCBSplitManager } from './multiwindow/SCBSplitManager';
import { DividerStyleConstants, WindowConstants } from '@ohos/commonconstants';
import { curves } from '@kit.ArkUI';
import { DeviceHelper } from '@ohos/frameworkwrapper';
import { SplitLifeCycle } from '@ohos/windowscene/src/main/ets/scene/session/SCBSplitParam';

const TAG = 'SCBDivider';
const log = LogHelper.getLogHelper(LogDomain.SCB, TAG);

enum TypeOfFixed {
  TYPE_UNDEFINED,
  TYPE_PRIMARY_MIN,
  TYPE_PRIMARY_MAX
}

@Component
export struct SCBDivider {
  @Link @Watch('onOrientationChanged')dividerParam: SCBDividerParam;
  @ObjectLink primarySceneParam: SceneParam;
  @ObjectLink secondarySceneParam: SceneParam;
  @Link sceneContainerSession: SCBSceneContainerSession;
  @Link screenProperty: SCBScreenProperty;
  onGestureChange: Function = (): void => {
  };
  onOneStepSplitExit?: (containerId?: number) => void;
  beginPrimaryWidth: number = 0;
  beginSecondaryWidth: number = 0;
  beginPrimaryHeight: number = 0;
  beginSecondaryHeight: number = 0;
  private beginDividerPositionX: number = 0;
  private beginDividerPositionY: number = 0;
  private beginPrimaryPosX: string = '0%';
  private beginPrimaryPosY: string = '0%';
  private beginPrimSizePct: number = 0;
  private beginSecSizePct: number = 0;
  private oldOrientation: boolean = this.dividerParam.isUpDownSplit();
  private preOffset: number = 0;
  private isVibration: boolean = false;
  private lastOffsetX: number = 0;
  private dragStartDisplayId: number = -1;
  private isAllowSetOffsize: boolean = true;
  private sysSceneSessionTouchable: boolean = true;
  private isDragHandlingEnabled: boolean = false;
  private hasEffectiveDrag: boolean = false;
  private hasEnteredExitZoneThisDrag: boolean = false;
  private isOneStepRebounding: boolean = false;
  private lastDragOffsetX: number = 0;
  private lastDragOffsetY: number = 0;
  @State private isShowSplitMenu: boolean = false;
  private static readonly MIN_EFFECTIVE_DRAG_DISTANCE_VP: number = 4;
  private static readonly EXIT_THRESHOLD_BUFFER_VP: number = 12;
  private static readonly EXIT_THRESHOLD_HYSTERESIS_VP: number = 8;
  private static readonly SWAP_DRAG_GUARD_WINDOW_MS: number = 280;
  private static readonly DRAG_REFRESH_INTERVAL_MS: number = 16;
  private lastDragRefreshTimeStamp: number = 0;
  private dividerAnimate: TransitionEffect = TransitionEffect.asymmetric(TransitionEffect.opacity(0.0)
    .combine(TransitionEffect.opacity(1.0))
    .animation({ curve: Curve.Sharp, duration: 150 }),
    TransitionEffect.opacity(1.0).combine(TransitionEffect.opacity(0.0))
      .animation({ curve: Curve.Sharp, duration: 150 }));
  // windowscene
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
  private buttonSessionInfo: SystemSessionInfo = {
    systemType: sceneSessionManager.SessionType.TYPE_PANEL,
    sceneName: 'SCBDividerButton',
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
  private dividerButtonSession: SCBSystemSceneSession = SCBSceneSessionManager.getInstance()
    .requestSystemSceneSession(this.buttonSessionInfo, undefined, false, this.screenProperty.screenId);
  private gestureRecord: SCBGestureRecord = new SCBGestureRecord(null);

  buildLog1() {
    log.showInfo('Split begin primaryW: ' + Number.parseFloat(this.primarySceneParam.width) + 'secondaryW: ' +
    Number.parseFloat(this.secondarySceneParam.width));
    return true;
  }

  private onOrientationChanged() {
    let isUpDownSplit = this.dividerParam.isUpDownSplit();
    if (this.oldOrientation === isUpDownSplit) {
      return;
    }
    log.showInfo('onOrientationChanged, isUpDownSplit: ' + isUpDownSplit);
    this.oldOrientation = isUpDownSplit;
    this.isShowSplitMenu = false;
    this.refreshOverlayScene();
    this.refreshSplitScene();
  }

  private closeSplitMenu(): void {
    this.isShowSplitMenu = false;
  }

  private onDividerTap(): void {
    if (this.dividerParam.isDividerDragging) {
      return;
    }
    if (this.isDividerInteractionBlocked()) {
      log.showInfo('swap animating/guard, skip split menu');
      this.closeSplitMenu();
      return;
    }
    this.isShowSplitMenu = !this.isShowSplitMenu;
  }

  private swapSplitFromMenu(): void {
    if (this.isDividerInteractionBlocked()) {
      this.closeSplitMenu();
      return;
    }
    log.showInfo('swap split from menu');
    this.closeSplitMenu();
    SCBSplitManager.getInstance().swapSplitSessions(this.sceneContainerSession, this.screenProperty);
  }

  private saveSplitCombo(): void {
    if (this.isDividerInteractionBlocked()) {
      this.closeSplitMenu();
      return;
    }
    SCBSplitManager.getInstance().saveSplitCombo(this.sceneContainerSession, () => {
      this.closeSplitMenu();
    });
  }

  @Builder
  private splitMenuBuilder() {
    Menu() {
      // 保存组合
      MenuItem({
        content: $r('app.string.save_to_split_combo')
      })
        .onClick(() => {
          this.saveSplitCombo();
        })
      // 互换
      MenuItem({
        content: this.dividerParam.isUpDownSplit() ?
          $r('app.string.oh_multiwindow_horizontal_exchange') :
          $r('app.string.oh_multiwindow_vertical_exchange')
      })
        .onClick(() => {
          this.swapSplitFromMenu();
        })
    }
    .font({ size: 16 })
    .width(220)
  }

  private getSplitWidth(needPrimaryWidth: boolean): number {
    if (this.dividerParam.isSplitPrimaryMode && needPrimaryWidth ||
      !this.dividerParam.isSplitPrimaryMode && !needPrimaryWidth) {
      return Number.parseFloat(this.dividerParam.primary.width) * 0.01 * px2vp(this.screenProperty.width);
    }
    return Number.parseFloat(this.dividerParam.secondary.width) * 0.01 * px2vp(this.screenProperty.width);
  }

  private getMinWidthPx(needPrimaryWidth: boolean): number {
    const currentDpi = SCBSceneSessionManager.getInstance().getCurrentDensityDpi();
    let density: number = 1;
    if (currentDpi > 0) {
      density = currentDpi / 160;
    }
    const halfScreenWidth = (this.screenProperty.width - vp2px(DividerStyleConstants.DIVIDER_HEIGHT)) / 2;
    if (this.dividerParam.isSplitPrimaryMode && needPrimaryWidth ||
      !this.dividerParam.isSplitPrimaryMode && !needPrimaryWidth) {
      return Math.min(this.dividerParam.primary.minWidth * density, halfScreenWidth);
    }
    return Math.min(this.dividerParam.secondary.minWidth * density, halfScreenWidth);
  }

  private getMinHeightPx(needPrimaryWidth: boolean): number {
    let splitWorkHeight = this.screenProperty.height - vp2px(DividerStyleConstants.DIVIDER_HEIGHT);
    const currentDpi = SCBSceneSessionManager.getInstance().getCurrentDensityDpi();
    let density: number = currentDpi > 0 ? currentDpi / 160 : vp2px(1);
    if (this.dividerParam.isSplitPrimaryMode && needPrimaryWidth ||
      !this.dividerParam.isSplitPrimaryMode && !needPrimaryWidth) {
      return Math.min(this.dividerParam.primary.minHeight * density, splitWorkHeight / 2);
    }
    return Math.min(this.dividerParam.secondary.minHeight * density, splitWorkHeight / 2);
  }

  private getSplitHeight(needPrimaryHeight: boolean): number {
    if (this.dividerParam.isSplitPrimaryMode && needPrimaryHeight ||
      !this.dividerParam.isSplitPrimaryMode && !needPrimaryHeight) {
      return Number.parseFloat(this.dividerParam.primary.height) * 0.01 * px2vp(this.screenProperty.height);
    }
    return Number.parseFloat(this.dividerParam.secondary.height) * 0.01 * px2vp(this.screenProperty.height);
  }

  /**
   * 拖动时更新分屏窗口与分隔线位置，兼容 splitOrderIsNotReverse（置换后 secondary 在左/上）
   */
  private updateSplitScenePositionForDrag(offset: number = 0): void {
    if (this.dividerParam.isUpDownSplit()) {
      this.updateSplitScenePosYForDrag(offset);
    } else {
      this.updateSplitScenePosXForDrag(offset);
    }
  }

  private updateSplitScenePosXForDrag(offsetX: number): void {
    const dividerRatio: number = DividerStyleConstants.DIVIDER_HEIGHT / px2vp(this.screenProperty.width);
    if (this.sceneContainerSession.isOneStepSplit()) {
      this.dividerParam.positionX = `${this.beginDividerPositionX + offsetX}`;
      return;
    }
    this.dividerParam.positionX = `${this.getSplitWidth(true)}`;
    if (this.dividerParam.splitOrderIsNotReverse) {
      if (this.dividerParam.secondary) {
        this.dividerParam.secondary.posX =
          `${(Number.parseFloat(this.dividerParam.primary.width) / 100 + dividerRatio) * 100}%`;
      }
    } else {
      if (this.dividerParam.secondary) {
        this.dividerParam.secondary.posX = this.dividerParam.needCutOut ?
          `${this.dividerParam.getAvoidXPct() * 100}%` : '0%';
      }
      if (this.dividerParam.primary) {
        this.dividerParam.primary.posX =
          `${(Number.parseFloat(this.dividerParam.secondary.width) / 100 + dividerRatio) * 100}%`;
      }
    }
  }

  private updateSplitScenePosYForDrag(offsetY: number): void {
    const statusbarHeight: number = this.getStatusBarHeight();
    const dividerRatio: number = DividerStyleConstants.DIVIDER_HEIGHT / px2vp(this.screenProperty.height);
    if (this.sceneContainerSession.isOneStepSplit()) {
      this.dividerParam.positionY = `${this.beginDividerPositionY + offsetY}`;
      return;
    }
    this.dividerParam.positionY = `${statusbarHeight + this.getSplitHeight(true)}`;
    if (this.dividerParam.splitOrderIsNotReverse) {
      if (this.dividerParam.secondary) {
        this.dividerParam.secondary.posY = `${(this.dividerParam.statusBarPct
          + Number.parseFloat(this.dividerParam.primary.height) / 100 + dividerRatio) * 100}%`;
      }
    } else {
      if (this.dividerParam.secondary) {
        this.dividerParam.secondary.posY = this.dividerParam.needCutOut ?
          `${(this.dividerParam.getAvoidYPct() + this.dividerParam.containerTranYPct) * 100}%` :
          `${(this.dividerParam.containerTranYPct + this.dividerParam.statusBarPct) * 100}%`;
      }
      if (this.dividerParam.primary) {
        this.dividerParam.primary.posY = `${(this.dividerParam.statusBarPct
          + Number.parseFloat(this.dividerParam.secondary.height) / 100 + dividerRatio) * 100}%`;
      }
    }
  }

  private updateWidthRatio(isFixed: boolean, type: TypeOfFixed, offsetX: number): void {
    if (isFixed) {
      switch (type) {
        case TypeOfFixed.TYPE_PRIMARY_MIN:
          animateTo({
            curve: Curve.EaseOut,
            duration: 200
          }, () => {
            const priMinWidth = this.getMinWidthPx(true) / this.screenProperty.width;
            const height = Number.parseFloat(this.dividerParam.primary.height) / 100;
            this.dividerParam.setScenePctSize(priMinWidth, height, true);
            const dividerRatio = DividerStyleConstants.DIVIDER_HEIGHT / px2vp(this.screenProperty.width);
            this.dividerParam.setScenePctSize(1 - priMinWidth - dividerRatio, height, false);
            this.updateSplitScenePositionForDrag();
            SCBSplitManager.getInstance().refreshSplitContainer(this.sceneContainerSession, this.screenProperty, true);
          })
          break;
        case TypeOfFixed.TYPE_PRIMARY_MAX:
          animateTo({
            curve: Curve.EaseOut,
            duration: 200
          }, () => {
            const secMinWidth = this.getMinWidthPx(false) / this.screenProperty.width;
            const height = Number.parseFloat(this.dividerParam.primary.height) / 100;
            this.dividerParam.setScenePctSize(secMinWidth, height, false);
            const dividerRatio = DividerStyleConstants.DIVIDER_HEIGHT / px2vp(this.screenProperty.width);
            this.dividerParam.setScenePctSize(1 - secMinWidth - dividerRatio, height, true);
            this.updateSplitScenePositionForDrag();
            SCBSplitManager.getInstance().refreshSplitContainer(this.sceneContainerSession, this.screenProperty, true);
          })
          break;
        default:
          break;
      }
      try {
        pointer.setPointerStyle(this.sysSceneSession?.session.persistentId, pointer.PointerStyle.DEFAULT);
      } catch (error) {
        log.showError(`Set pointer style failed, error: ${JSON.stringify(error, ['code', 'message'])}`);
      }
    } else {
      const height = Number.parseFloat(this.dividerParam.primary.height) / 100;
      const offsetXRatio = offsetX / px2vp(this.screenProperty.width);
      this.dividerParam.setScenePctSize(this.beginPrimaryWidth + offsetXRatio, height, true);
      this.dividerParam.setScenePctSize(this.beginSecondaryWidth - offsetXRatio, height, false);
      this.updateSplitScenePositionForDrag(offsetX);
      if (!this.shouldThrottleRefreshSplitContainer()) {
        SCBSplitManager.getInstance().refreshSplitContainer(this.sceneContainerSession, this.screenProperty, false);
      }
      if (!this.sceneContainerSession.isOneStepSplit()) {
        const primaryWidth = Math.floor(this.getSplitWidth(true));
        const secondaryWidth = Math.floor(this.getSplitWidth(false));
        const minWidth = StyleConstants.DEFAULT_SPLIT_EXIT_MIN_THRESHOLD_HEIGHT;
        if (this.preOffset > offsetX) {
          if (primaryWidth <= minWidth && !this.isVibration) {
            this.isVibration = true;
            vibratorMgr.startVibration(CommonConstants.VIBRATION_EFFECT_DRAG,
              CommonConstants.VIBRATION_ATTRIBUTE_LONG_PRESS, TAG);
          }
          if (primaryWidth > minWidth) {
            this.isVibration = false;
          }
        }
        if (this.preOffset < offsetX) {
          if (secondaryWidth <= minWidth && !this.isVibration) {
            this.isVibration = true;
            vibratorMgr.startVibration(CommonConstants.VIBRATION_EFFECT_DRAG,
              CommonConstants.VIBRATION_ATTRIBUTE_LONG_PRESS, TAG);
          }
          if (secondaryWidth > minWidth) {
            this.isVibration = false;
          }
        }
        this.preOffset = offsetX;
      } else {
        if (this.preOffset < offsetX) {
          const positionX = Number.parseFloat(this.dividerParam.positionX);
          const minWidth = this.dividerParam.primary.minWidth;
          if (positionX >= minWidth && !this.isVibration) {
            this.isVibration = true;
            vibratorMgr.startVibration(CommonConstants.VIBRATION_EFFECT_DRAG,
              CommonConstants.VIBRATION_ATTRIBUTE_LONG_PRESS, TAG);
          }
          if (positionX < minWidth) {
            this.isVibration = false;
          }
        }
        this.preOffset = offsetX;
      }
    }
  }

  private updateHeightRatio(isFixed: boolean, type: TypeOfFixed, offsetY: number): void {
    if (isFixed) {
      switch (type) {
        case TypeOfFixed.TYPE_PRIMARY_MIN:
          animateTo({
            curve: Curve.EaseOut,
            duration: 200
          }, () => {
            const priMinHeight = this.getMinHeightPx(true) / this.screenProperty.height;
            const width = Number.parseFloat(this.dividerParam.primary.width) / 100;
            this.dividerParam.setScenePctSize(width, priMinHeight, true);
            this.dividerParam.setScenePctSize(width, this.beginPrimaryHeight +
            this.beginSecondaryHeight - priMinHeight, false);
            this.updateSplitScenePositionForDrag();
            SCBSplitManager.getInstance().refreshSplitContainer(this.sceneContainerSession, this.screenProperty, true);
          })
          break;
        case TypeOfFixed.TYPE_PRIMARY_MAX:
          animateTo({
            curve: Curve.EaseOut,
            duration: 200
          }, () => {
            const secMinHeight = this.getMinHeightPx(false) / this.screenProperty.height;
            const width = Number.parseFloat(this.dividerParam.primary.width) / 100;
            this.dividerParam.setScenePctSize(width, this.beginPrimaryHeight +
            this.beginSecondaryHeight - secMinHeight, true);
            this.dividerParam.setScenePctSize(width, secMinHeight, false);
            this.updateSplitScenePositionForDrag();
            SCBSplitManager.getInstance().refreshSplitContainer(this.sceneContainerSession, this.screenProperty, true);
          })
          break;
        default:
          break;
      }
      try {
        pointer.setPointerStyle(this.sysSceneSession?.session?.persistentId, pointer.PointerStyle.DEFAULT);
      } catch (error) {
        log.showError(`Set pointer style failed, error: ${JSON.stringify(error, ['code', 'message'])}`);
      }
    } else {
      const width = Number.parseFloat(this.dividerParam.primary.width) / 100;
      const offsetYRatio = offsetY / px2vp(this.screenProperty.height);
      this.dividerParam.setScenePctSize(width, this.beginPrimaryHeight + offsetYRatio, true);
      this.dividerParam.setScenePctSize(width, this.beginSecondaryHeight - offsetYRatio, false);
      this.updateSplitScenePositionForDrag(offsetY);
      if (!this.shouldThrottleRefreshSplitContainer()) {
        SCBSplitManager.getInstance().refreshSplitContainer(this.sceneContainerSession, this.screenProperty, false);
      }
      if (!this.sceneContainerSession.isOneStepSplit()) {
        const primaryHeight = Math.floor(this.getSplitHeight(true));
        const secondaryHeight = Math.floor(this.getSplitHeight(false));
        const minHeight = StyleConstants.DEFAULT_SPLIT_EXIT_MIN_THRESHOLD_HEIGHT;
        if (this.preOffset > offsetY) {
          if (primaryHeight <= minHeight && !this.isVibration) {
            this.isVibration = true;
            vibratorMgr.startVibration(CommonConstants.VIBRATION_EFFECT_DRAG,
              CommonConstants.VIBRATION_ATTRIBUTE_LONG_PRESS, TAG);
          }
          if (primaryHeight > minHeight) {
            this.isVibration = false;
          }
        }
        if (this.preOffset < offsetY) {
          if (secondaryHeight <= minHeight && !this.isVibration) {
            this.isVibration = true;
            vibratorMgr.startVibration(CommonConstants.VIBRATION_EFFECT_DRAG,
              CommonConstants.VIBRATION_ATTRIBUTE_LONG_PRESS, TAG);
          }
          if (secondaryHeight > minHeight) {
            this.isVibration = false;
          }
        }
        this.preOffset = offsetY;
      } else {
        if (this.preOffset < offsetY) {
          const positionY = Number.parseFloat(this.dividerParam.positionY);
          const minHeight = this.dividerParam.primary.minHeight;
          if (positionY >= minHeight && !this.isVibration) {
            this.isVibration = true;
            vibratorMgr.startVibration(CommonConstants.VIBRATION_EFFECT_DRAG,
              CommonConstants.VIBRATION_ATTRIBUTE_LONG_PRESS, TAG);
          }
          if (positionY < minHeight) {
            this.isVibration = false;
          }
        }
        this.preOffset = offsetY;
      }
    }
  }

  private getStatusBarHeight(): number {
    if (DeviceHelper.isPad()) {
      return 0;
    }
    let statusBarH: number = px2vp(windowMgr.getWindowPosition(WindowConstants.WINDOW_NAME_STATUS_BAR).height);
    if (statusBarH !== 0) {
      statusBarH++;
    }
    return Math.ceil(statusBarH);
  }

  private exitSplit(sessionIdPara?: number): void {
    log.showInfo(`exit split, session:${sessionIdPara} on the top`);
    this.dividerParam.init();
    const action = new SCBGestureAction({
      id: SCBGestureActionId.EXIT_SPLIT,
      sessionId: sessionIdPara,
    });
    this.onGestureChange && this.onGestureChange(action);
  }

  private refreshOverlayScene(): boolean {
    const shouldFollowOneStepDivider: boolean =
      this.sceneContainerSession.isOneStepSplit() && !this.dividerParam.isUpDownSplit();
    if (!this.isAllowSetOffsize && !shouldFollowOneStepDivider) {
      return true;
    }
    const offsetX: number = shouldFollowOneStepDivider ? vp2px(this.getPositionX()) : vp2px(this.getSplitWidth(true));
    if (this.lastOffsetX !== offsetX) {
      this.sysSceneSession?.session.setOffset(offsetX, 0);
      this.lastOffsetX = offsetX;
    }
    if (this.sysSceneSessionTouchable !== this.sceneContainerSession.isActive) {
      this.sysSceneSessionTouchable = this.sceneContainerSession.isActive;
      this.sysSceneSession?.session.setTouchable(this.sysSceneSessionTouchable);
    }
    return true;
  }

  private processTouchEvent(event: TouchEvent): void {
    if (event.type === TouchType.Down) {
      this.sceneContainerSession.needRenderSplitBackgroundColor
        .backgroundColor = $r('sys.color.ohos_id_color_background');
    }
  }

  private getExitThresholdWidthVp(): number {
    return Math.max(0, StyleConstants.DEFAULT_SPLIT_EXIT_MIN_THRESHOLD_WIDTH -
      SCBDivider.EXIT_THRESHOLD_BUFFER_VP);
  }

  private getExitThresholdHeightVp(): number {
    return Math.max(0, StyleConstants.DEFAULT_SPLIT_EXIT_MIN_THRESHOLD_HEIGHT -
      SCBDivider.EXIT_THRESHOLD_BUFFER_VP);
  }

  private getExitRecoverThresholdWidthVp(): number {
    return this.getExitThresholdWidthVp() + SCBDivider.EXIT_THRESHOLD_HYSTERESIS_VP;
  }

  private getExitRecoverThresholdHeightVp(): number {
    return this.getExitThresholdHeightVp() + SCBDivider.EXIT_THRESHOLD_HYSTERESIS_VP;
  }

  private updateExitZoneStateForCurrentSize(): void {
    if (this.sceneContainerSession.isOneStepSplit()) {
      this.hasEnteredExitZoneThisDrag = false;
      return;
    }
    const primarySize = this.dividerParam.isUpDownSplit() ? this.getSplitHeight(true) : this.getSplitWidth(true);
    const secondarySize = this.dividerParam.isUpDownSplit() ? this.getSplitHeight(false) : this.getSplitWidth(false);
    const enterThreshold = this.dividerParam.isUpDownSplit() ? this.getExitThresholdHeightVp() : this.getExitThresholdWidthVp();
    const recoverThreshold = this.dividerParam.isUpDownSplit() ?
      this.getExitRecoverThresholdHeightVp() : this.getExitRecoverThresholdWidthVp();
    if (primarySize <= enterThreshold || secondarySize <= enterThreshold) {
      this.hasEnteredExitZoneThisDrag = true;
      return;
    }
    if (primarySize >= recoverThreshold && secondarySize >= recoverThreshold) {
      this.hasEnteredExitZoneThisDrag = false;
    }
  }

  private refreshSplitScene(allowExitSplit: boolean = true): void {
    if (this.dividerParam.isUpDownSplit()) {
      this.refreshSceneHeight(allowExitSplit);
    } else {
      this.refreshSceneWidth(allowExitSplit);
    }
  }

  private refreshSceneWidth(allowExitSplit: boolean = true): void {
    if (this.sceneContainerSession && this.sceneContainerSession.primarySession &&
    this.sceneContainerSession.secondarySession) {
      const exitThresholdWidth = this.getExitThresholdWidthVp();
      const primaryWidth = this.getSplitWidth(true);
      const secondaryWidth = this.getSplitWidth(false);
      const primaryModeSession = this.dividerParam.isSplitPrimaryMode ?
        this.sceneContainerSession.primarySession : this.sceneContainerSession.secondarySession;
      const secondaryModeSession = this.dividerParam.isSplitPrimaryMode ?
        this.sceneContainerSession.secondarySession : this.sceneContainerSession.primarySession;
      if (allowExitSplit && primaryWidth <= exitThresholdWidth) {
        this.exitSplit(secondaryModeSession.persistentId);
      } else if (allowExitSplit && secondaryWidth <= exitThresholdWidth) {
        this.exitSplit(primaryModeSession.persistentId);
      } else if (primaryWidth > exitThresholdWidth &&
        vp2px(primaryWidth) <= this.getMinWidthPx(true)) {
        this.updateWidthRatio(true, TypeOfFixed.TYPE_PRIMARY_MIN, 0);
      } else if (secondaryWidth > exitThresholdWidth &&
        vp2px(secondaryWidth) <= this.getMinWidthPx(false)) {
        this.updateWidthRatio(true, TypeOfFixed.TYPE_PRIMARY_MAX, 0);
      }
      this.isAllowSetOffsize = true;
      this.refreshOverlayScene();
    }
  }

  private refreshSceneHeight(allowExitSplit: boolean = true): void {
    if (this.sceneContainerSession && this.sceneContainerSession.primarySession &&
    this.sceneContainerSession.secondarySession) {
      const exitThresholdHeight = this.getExitThresholdHeightVp();
      const primaryHeight = this.getSplitHeight(true);
      const secondaryHeight = this.getSplitHeight(false);
      const primaryModeSession = this.dividerParam.isSplitPrimaryMode ?
        this.sceneContainerSession.primarySession : this.sceneContainerSession.secondarySession;
      const secondaryModeSession = this.dividerParam.isSplitPrimaryMode ?
        this.sceneContainerSession.secondarySession : this.sceneContainerSession.primarySession;
      if (allowExitSplit && primaryHeight <= exitThresholdHeight) {
        this.exitSplit(secondaryModeSession.persistentId);
      } else if (allowExitSplit && secondaryHeight <= exitThresholdHeight) {
        this.exitSplit(primaryModeSession.persistentId);
      } else if (primaryHeight > exitThresholdHeight &&
        vp2px(primaryHeight) <= this.getMinHeightPx(true)) {
        this.updateHeightRatio(true, TypeOfFixed.TYPE_PRIMARY_MIN, 0);
      } else if (secondaryHeight > exitThresholdHeight &&
        vp2px(secondaryHeight) <= this.getMinHeightPx(false)) {
        this.updateHeightRatio(true, TypeOfFixed.TYPE_PRIMARY_MAX, 0);
      }
    }
  }

  private getScaleCenterX(): number {
    if (this.dividerParam.isUpDownSplit()) {
      return px2vp(this.getDividerWidth()) / 2;
    }
    return this.sceneContainerSession.getSceneContainerWidth() / 2 - this.getPositionX() +
      (DividerStyleConstants.DIVIDER_BUTTON_HOT_WIDTH - DividerStyleConstants.DIVIDER_HEIGHT) / 2;
  }

  private getScaleCenterY(): number {
    if (this.dividerParam.isUpDownSplit()) {
      const startBarHeight = windowMgr.getWindowPosition(WindowConstants.WINDOW_NAME_STATUS_BAR).height;
      return this.sceneContainerSession.getSceneContainerHeight() / 2 + px2vp(startBarHeight) - this.getPositionY() +
        (DividerStyleConstants.DIVIDER_BUTTON_HOT_WIDTH - DividerStyleConstants.DIVIDER_HEIGHT) / 2;
    }
    return px2vp(this.getDividerHeight()) / 2;
  }

  aboutToAppear() {
    if (!this.sysSceneSession) {
      this.sysSceneSession = SCBSceneSessionManager.getInstance().requestSystemSceneSession(
        this.systemSessionInfo, undefined, false, this.screenProperty.screenId);
      this.sysSceneSession.setActive(true);
    }
    if (!this.dividerButtonSession) {
      this.dividerButtonSession = SCBSceneSessionManager.getInstance().requestSystemSceneSession(
        this.buttonSessionInfo, undefined, false, this.screenProperty.screenId);
      this.dividerButtonSession.setActive(true);
    }
    this.sysSceneSession?.setVisibility(true);
    this.sceneContainerSession.dividerSession = this.sysSceneSession;
    this.sceneContainerSession.dividerButtonSession = this.dividerButtonSession;
    if (!SCBSceneSessionManager.getInstance().isCoreEnable) {
      SCBSceneSessionManager.getInstance().refreshZOrder();
    }
    this.isAllowSetOffsize = true;
    this.refreshOverlayScene();
    this.sceneContainerSession.registerRefreshSplitSceneCallback(() => {
      this.refreshSplitScene();
    })
  }

  aboutToDisappear() {
    this.isOneStepRebounding = false;
    this.isDragHandlingEnabled = false;
    if (!this.sysSceneSession) {
      return;
    }
    this.isAllowSetOffsize = true;
    this.refreshOverlayScene();
    if (this.sceneContainerSession.dividerSession === this.sysSceneSession) {
      this.sceneContainerSession.dividerSession = null;
    }
    if (this.sceneContainerSession.dividerButtonSession === this.dividerButtonSession) {
      this.sceneContainerSession.dividerButtonSession = null;
    }
    SCBSceneSessionManager.getInstance().requestSystemSceneSessionDestruction(
      this.sysSceneSession, this.screenProperty.screenId);
    SCBSceneSessionManager.getInstance().requestSystemSceneSessionDestruction(
      this.dividerButtonSession, this.screenProperty.screenId);
    this.sceneContainerSession.unregisterRefreshSplitSceneCallback();
  }

  private onActionStart(event: GestureEvent): void {
    this.closeSplitMenu();
    if (!this.sceneContainerSession?.isSplit) {
      this.isDragHandlingEnabled = false;
      return;
    }
    if (this.isDividerInteractionBlocked()) {
      this.isDragHandlingEnabled = false;
      return;
    }
    this.isDragHandlingEnabled = true;
    this.hasEffectiveDrag = false;
    this.hasEnteredExitZoneThisDrag = false;
    this.lastDragOffsetX = 0;
    this.lastDragOffsetY = 0;
    this.dividerParam.isDividerDragging = true;
    this.gestureRecord.recordCurGesture(GestureNavigationState.START, event);

    if (this.sceneContainerSession.primarySession) {
      SCBSceneSessionManager.getInstance().requestToTop(
        this.sceneContainerSession.primarySession.sceneInfo.screenId,
        this.sceneContainerSession.primarySession.session.persistentId);
    }
    this.beginPrimaryWidth = Number.parseFloat(this.dividerParam.isSplitPrimaryMode ?
      this.dividerParam.primary.width : this.dividerParam.secondary.width) / 100;;
    this.beginSecondaryWidth = Number.parseFloat(this.dividerParam.isSplitPrimaryMode ?
      this.dividerParam.secondary.width : this.dividerParam.primary.width) / 100;;
    this.beginPrimaryHeight = Number.parseFloat(this.dividerParam.isSplitPrimaryMode ?
      this.dividerParam.primary.height : this.dividerParam.secondary.height) / 100;
    this.beginSecondaryHeight = Number.parseFloat(this.dividerParam.isSplitPrimaryMode ?
      this.dividerParam.secondary.height : this.dividerParam.primary.height) / 100;
    this.beginDividerPositionX = this.getPositionX();
    this.beginDividerPositionY = this.getPositionY();
    this.beginPrimaryPosX = this.dividerParam.primary.posX;
    this.beginPrimaryPosY = this.dividerParam.primary.posY;
    this.beginPrimSizePct = this.dividerParam.primSizePct;
    this.beginSecSizePct = this.dividerParam.secSizePct;
    if (this.sceneContainerSession.primarySession && this.sceneContainerSession.secondarySession) {
      this.refreshOverlayScene();
    }
    this.dragStartDisplayId = event?.targetDisplayId ?? -1;
    this.updateSplitSizeChangeReason(sceneSessionManager.SessionSizeChangeReason.SPLIT_DRAG_START);
  }

  private recoverToBeforeEnterSplit(sceneSession: SCBSceneSession | null): void {
    if (sceneSession?.sessionData.lastWindowMode === SCBSceneMode.FULLSCREEN &&
    sceneSession?.isSupportFullScreenMode()) {
      SCBSceneSessionManager.getInstance()
        .maximize(this.screenProperty.screenId, sceneSession?.session.persistentId);
    } else {
      SCBSceneSessionManager.getInstance()
        .processRecover(this.screenProperty.screenId, sceneSession?.session.persistentId);
    }
  }

  private onActionUpdate(event: GestureEvent): void {
    if (!this.isDragHandlingEnabled) {
      return;
    }
    log.showInfo(`onActionUpdate`);
    this.gestureRecord.recordCurGesture(GestureNavigationState.UPDATE, event);
    this.isAllowSetOffsize = false;
    this.updateSplitSizeChangeReason(sceneSessionManager.SessionSizeChangeReason.SPLIT_DRAG);
    this.dividerParam.enableUseBlurStandIn(true);
    const offset = this.getOffset(event);
    this.lastDragOffsetX = offset.x as number;
    this.lastDragOffsetY = offset.y as number;
    if (!this.hasEffectiveDrag) {
      const axisOffset = this.dividerParam.isUpDownSplit() ? Math.abs(offset.y as number) : Math.abs(offset.x as number);
      this.hasEffectiveDrag = axisOffset >= SCBDivider.MIN_EFFECTIVE_DRAG_DISTANCE_VP;
    }
    if (this.dividerParam.isUpDownSplit()) {
      this.updateHeightRatio(false, TypeOfFixed.TYPE_UNDEFINED, (offset.y as number));
    } else {
      this.updateWidthRatio(false, TypeOfFixed.TYPE_UNDEFINED, (offset.x as number));
    }
    this.updateExitZoneStateForCurrentSize();
  }

  private updateSplitSizeChangeReason(reason: sceneSessionManager.SessionSizeChangeReason): void {
    this.sceneContainerSession.primarySession?.updateSizeChangeReason(reason);
    this.sceneContainerSession.secondarySession?.updateSizeChangeReason(reason);
  }

  private getOffset(event?: GestureEvent): Position {
    if ((!!event) && (!!this.gestureRecord.startEvent)) {
      let x: number = event.offsetX;
      let y: number = event.offsetY;
      if (SCBSceneSessionManager.getInstance().isCoreEnable) {
        if (event.fingerList.length > 0 && !!event.fingerList[0]) {
          let startX: number = this.gestureRecord.startEvent?.fingerList[0].displayX;
          let startY: number = this.gestureRecord.startEvent?.fingerList[0].displayY;
          x = event.fingerList[0].displayX - startX;
          y = event.fingerList[0].displayY - startY;
        } else {
          // once fingerList null, use pre offset
          x = this.gestureRecord.preOffsetX;
          y = this.gestureRecord.preOffsetY;
          log.showError(`get getOffset event:${event.fingerList.length} abd fingerList[0] is null`);
        }
      }
      return { x: Number(x.toFixed(1)), y: Number(y.toFixed(1)) };
    } else {
      log.showError(`get getOffset dragging event:${!!event} start:${!!this.gestureRecord.startEvent} failed`);
      return { x: 0, y: 0 };
    }
  }

  private onActionCancel(): void {
    if (!this.isDragHandlingEnabled) {
      return;
    }
    this.gestureRecord.recordCurGesture(GestureNavigationState.CANCEL);
    this.stopDrag(false);
  }

  private onActionEnd(event?: GestureEvent): void {
    if (!this.isDragHandlingEnabled) {
      return;
    }
    if (event) {
      const offset = this.getOffset(event);
      this.lastDragOffsetX = offset.x as number;
      this.lastDragOffsetY = offset.y as number;
    }
    this.gestureRecord.recordCurGesture(GestureNavigationState.END);
    this.stopDrag();
  }

  private shouldThrottleRefreshSplitContainer(): boolean {
    const now: number = Date.now();
    if (now - this.lastDragRefreshTimeStamp < SCBDivider.DRAG_REFRESH_INTERVAL_MS) {
      return true;
    }
    this.lastDragRefreshTimeStamp = now;
    return false;
  }

  private isDividerInteractionBlocked(): boolean {
    return this.sceneContainerSession.splitParam.getLifeCycle() === SplitLifeCycle.EXIT_SPLIT_TO_ONESTEP ||
      this.isOneStepRebounding || SCBSplitManager.getInstance().checkIsSwapSplitAnimating() ||
      SCBSplitManager.getInstance().isSwapSplitInGuardWindow(SCBDivider.SWAP_DRAG_GUARD_WINDOW_MS);
  }

  private stopDrag(commitOneStepDrag: boolean = true) {
    this.isAllowSetOffsize = true;
    if (this.sceneContainerSession.primarySession && this.sceneContainerSession.secondarySession) {
      this.refreshOverlayScene();
    }
    const hadEffectiveDrag: boolean = this.hasEffectiveDrag;
    const wasOneStepSplit: boolean = this.sceneContainerSession.isOneStepSplit();
    this.dividerParam.isDividerDragging = false;
    this.updateSplitSizeChangeReason(sceneSessionManager.SessionSizeChangeReason.SPLIT_DRAG_END);
    if (this.hasEffectiveDrag && !wasOneStepSplit) {
      this.refreshSplitScene(this.hasEnteredExitZoneThisDrag);
      this.dividerParam.syncSizePctFromSceneParam();
      SCBSplitManager.getInstance().refreshSplitContainer(this.sceneContainerSession, this.screenProperty, true);
      SCBSplitManager.getInstance().notifySplitLayoutChangedAfterEffectiveDrag(this.sceneContainerSession);
    }
    this.dividerParam.enableUseBlurStandIn(false);
    this.preOffset = 0;
    this.isVibration = false;
    this.isDragHandlingEnabled = false;
    this.hasEffectiveDrag = false;
    this.hasEnteredExitZoneThisDrag = false;
    if (wasOneStepSplit) {
      this.handleOneStepStopDrag(commitOneStepDrag && hadEffectiveDrag);
    }
  }

  private handleOneStepStopDrag(hadEffectiveDrag: boolean): void {
    const isUpDownSplit = this.dividerParam.isUpDownSplit();
    const dragOffset = isUpDownSplit ? this.lastDragOffsetY : this.lastDragOffsetX;
    const isExitDrag: boolean = hadEffectiveDrag && dragOffset <= -SCBDivider.MIN_EFFECTIVE_DRAG_DISTANCE_VP;
    const isExpandDrag: boolean = hadEffectiveDrag && dragOffset >= SCBDivider.MIN_EFFECTIVE_DRAG_DISTANCE_VP;
    const positionDivider: number = isUpDownSplit ? this.getPositionY() : this.getPositionX();
    const expandThreshold: number = isUpDownSplit ?
      this.dividerParam.primary.minHeight : this.dividerParam.primary.minWidth;
    const shouldExpandOneStep: boolean = isExpandDrag && positionDivider >= expandThreshold;
    log.showInfo(`handleOneStepStopDrag offset:${dragOffset} position:${positionDivider}` +
      ` threshold:${expandThreshold} effective:${hadEffectiveDrag}` +
      ` exit:${isExitDrag} expand:${shouldExpandOneStep}`);
    if (isExitDrag && this.onOneStepSplitExit) {
      this.onOneStepSplitExit(this.sceneContainerSession.containerId);
      return;
    }
    if (shouldExpandOneStep) {
      if (!this.sceneContainerSession.primarySession && this.sceneContainerSession.secondarySession) {
        const sessionIdTemp: number | undefined = this.sceneContainerSession.secondarySession.session.persistentId;
        log.showInfo(`expand split, primarySession is null`);
        this.exitSplit(sessionIdTemp);
      } else if (this.sceneContainerSession.primarySession && !this.sceneContainerSession.secondarySession) {
        const sessionIdTemp: number | undefined = this.sceneContainerSession.primarySession.session.persistentId;
        log.showInfo(`expand split, secondarySession is null`);
        this.exitSplit(sessionIdTemp);
      }
      return;
    }
    this.isOneStepRebounding = true;
    animateToImmediately({
      curve: curves.springMotion(0.55, 0.85),
      delay: 0,
      onFinish: () => {
        log.showInfo('one step split end');
        const oneStepTrans: number =
          this.dividerParam.calOneStepDefaultTrans(this.sceneContainerSession.screenProperty);
        this.dividerParam.setOneStepDefaultPos(oneStepTrans, this.sceneContainerSession.screenProperty);
        this.dividerParam.notifyPositionChange();
        SCBSplitManager.getInstance()
          .refreshSplitContainer(this.sceneContainerSession, this.sceneContainerSession.screenProperty);
        this.refreshOverlayScene();
        this.isOneStepRebounding = false;
      }
    }, () => {
      this.dividerParam.setScenePctSize(this.beginPrimaryWidth, this.beginPrimaryHeight, true);
      this.dividerParam.setScenePctSize(this.beginSecondaryWidth, this.beginSecondaryHeight, false);
      this.dividerParam.primSizePct = this.beginPrimSizePct;
      this.dividerParam.secSizePct = this.beginSecSizePct;
      this.dividerParam.primary.posX = this.beginPrimaryPosX;
      this.dividerParam.primary.posY = this.beginPrimaryPosY;
      this.dividerParam.positionX = `${this.beginDividerPositionX}`;
      this.dividerParam.positionY = `${this.beginDividerPositionY}`;
      this.dividerParam.notifyPositionChange();
    })
  }

  private onDividerHover(isHover: boolean, event: HoverEvent, persistentId: number): void {
    if (this.sceneContainerSession.primarySession && this.sceneContainerSession.secondarySession) {
      let pointerStyle = pointer.PointerStyle.DEFAULT;
      if (isHover && event.source === SourceType.Mouse) {
        if (this.dividerParam.isUpDownSplit()) {
          pointerStyle = pointer.PointerStyle.NORTH_SOUTH;
        } else {
          pointerStyle = pointer.PointerStyle.WEST_EAST;
        }
      }
      log.showError(`Set pointer style, id: ${persistentId}, style: ${pointerStyle}`);
      try {
        pointer.setPointerStyle(persistentId, pointerStyle);
      } catch (error) {
        log.showError(`Set pointer style failed, error: ${JSON.stringify(error, [`code`, `message`])}`);
      }
    }
    this.refreshOverlayScene();
  }

  private getPositionY(): number {
    if (this.dividerParam.positionY.includes('%')) {
      return px2vp(this.screenProperty.height) * Number.parseFloat(this.dividerParam.positionY) * 0.01;
    }
    return Number.parseFloat(this.dividerParam.positionY);
  }

  private getPositionX(): number {
    if (this.dividerParam.positionX.includes('%')) {
      return px2vp(this.screenProperty.width) * Number.parseFloat(this.dividerParam.positionX) * 0.01;
    }
    return Number.parseFloat(this.dividerParam.positionX);
  }

  private getDividerWidth(): number {
    let dividerWidth = vp2px(DividerStyleConstants.DIVIDER_HEIGHT);
    if (typeof this.sceneContainerSession.dividerParam.dividerWidth === 'number') {
      dividerWidth = vp2px(this.sceneContainerSession.dividerParam.dividerWidth);
    }
    if (this.dividerParam.isUpDownSplit()) {
      return dividerWidth;
    }
    const posX = vp2px(this.getPositionX());
    return Math.round(posX - Math.round(posX) + dividerWidth);
  }

  private getDividerHeight(): number {
    let dividerHeight = vp2px(DividerStyleConstants.DIVIDER_HEIGHT);
    if (typeof this.sceneContainerSession.dividerParam.dividerHeight === 'number') {
      dividerHeight = vp2px(this.sceneContainerSession.dividerParam.dividerHeight);
    }
    if (this.dividerParam.isUpDownSplit()) {
      const primaryHeight = vp2px(this.getSplitHeight(true));
      return Math.round(primaryHeight - Math.round(primaryHeight) + dividerHeight);
    }
    return Math.round(dividerHeight);
  }

  private getDividerPosition(): Position {
    if (this.dividerParam.isUpDownSplit()) {
      return {
        x: Math.round(vp2px(this.getPositionX())) + 'px',
        y: Math.round(vp2px(this.getPositionY())) -
        Math.round((vp2px(DividerStyleConstants.DIVIDER_BUTTON_HOT_WIDTH) - this.getDividerHeight()) / 2) + 'px'
      };
    }
    return {
      x: Math.round(vp2px(this.getPositionX())) -
      Math.round((vp2px(DividerStyleConstants.DIVIDER_BUTTON_HOT_WIDTH) - this.getDividerWidth()) / 2) + 'px',
      y: Math.round(vp2px(this.getPositionY())) + 'px'
    };
  }

  private getResponseRegion(width: number): Rectangle {
    if (this.dividerParam.isUpDownSplit()) {
      return {
        x: (DividerStyleConstants.DIVIDER_BUTTON_HEIGHT - DividerStyleConstants.DIVIDER_BUTTON_HOT_HEIGHT) / 2,
        y: (DividerStyleConstants.DIVIDER_BUTTON_WIDTH - width) / 2,
        width: DividerStyleConstants.DIVIDER_BUTTON_HOT_HEIGHT,
        height: width
      };
    }
    return {
      x: (DividerStyleConstants.DIVIDER_BUTTON_WIDTH - width) / 2,
      y: (DividerStyleConstants.DIVIDER_BUTTON_HEIGHT - DividerStyleConstants.DIVIDER_BUTTON_HOT_HEIGHT) / 2,
      width: width,
      height: DividerStyleConstants.DIVIDER_BUTTON_HOT_HEIGHT
    };
  }

  build() {
    if (this.refreshOverlayScene()) {
      Stack({ alignContent: Alignment.Center }) {
        WindowScene(this.sysSceneSession?.session.persistentId) {
          Stack({ alignContent: Alignment.Center }) {
          }
          .width('100%')
          .height('100%')
        }
        .width(this.getDividerWidth() + 'px')
        .height(this.getDividerHeight() + 'px')

        WindowScene(this.dividerButtonSession?.session.persistentId) {
          Stack({ alignContent: Alignment.Center }) {
            if (this.sceneContainerSession.isOneStepSplit()) {
              Button()
                .padding(0)
                .id(`${TAG}_Button_Divider`)
                .backgroundColor('#FFFFFF')
                .width(this.dividerParam.isUpDownSplit() ? DividerStyleConstants.DIVIDER_BUTTON_HEIGHT :
                  DividerStyleConstants.DIVIDER_BUTTON_WIDTH + 'vp')
                .height(this.dividerParam.isUpDownSplit() ? DividerStyleConstants.DIVIDER_BUTTON_WIDTH :
                  DividerStyleConstants.DIVIDER_BUTTON_HEIGHT + 'vp')
                .responseRegion(this.getResponseRegion(DividerStyleConstants.DIVIDER_BUTTON_HOT_WIDTH))
                .mouseResponseRegion(this.getResponseRegion(DividerStyleConstants.DIVIDER_HEIGHT))
                .onTouch((event: TouchEvent) => {
                  this.processTouchEvent(event);
                })
                .gesture(GestureGroup(GestureMode.Exclusive,
                  PanGesture({ distance: 1 })
                    .onActionStart((event: GestureEvent) => this.onActionStart(event))
                    .onActionUpdate((event: GestureEvent) => this.onActionUpdate(event))
                    .onActionCancel(() => this.onActionCancel())
                    .onActionEnd((event: GestureEvent) => this.onActionEnd(event))
                ))
                .onHover((isHover: boolean, event: HoverEvent) => {
                  this.onDividerHover(isHover, event, this.dividerButtonSession?.session?.persistentId);
                })
            } else  {
              Flex({direction: this.dividerParam.isUpDownSplit() ? FlexDirection.Row : FlexDirection.Column, justifyContent: FlexAlign.Center}) {
                ForEach([0, 1, 2], (index: number) => {
                  Row()
                    .margin({
                      left: this.dividerParam.isUpDownSplit() ? DividerStyleConstants.DIVIDER_CIRCLE_MARGIN : 0,
                      right: this.dividerParam.isUpDownSplit() ? DividerStyleConstants.DIVIDER_CIRCLE_MARGIN : 0,
                      top: this.dividerParam.isUpDownSplit() ? 0 : DividerStyleConstants.DIVIDER_CIRCLE_MARGIN,
                      bottom: this.dividerParam.isUpDownSplit() ? 0 : DividerStyleConstants.DIVIDER_CIRCLE_MARGIN,
                    })
                    .id(`${TAG}_Button_Divider_${index}`)
                    .backgroundColor('#FFFFFF')
                    .width(this.dividerParam.isUpDownSplit() ? DividerStyleConstants.DIVIDER_CIRCLE_WIDTH + 'vp':
                      DividerStyleConstants.DIVIDER_CIRCLE_HEIGHT + 'vp')
                    .height(this.dividerParam.isUpDownSplit() ? DividerStyleConstants.DIVIDER_CIRCLE_HEIGHT + 'vp':
                      DividerStyleConstants.DIVIDER_CIRCLE_WIDTH + 'vp')
                    .borderRadius(this.dividerParam.isUpDownSplit() ? DividerStyleConstants.DIVIDER_CIRCLE_WIDTH / 2 :
                      DividerStyleConstants.DIVIDER_CIRCLE_HEIGHT / 2)
                })
              }
              .width(this.dividerParam.isUpDownSplit() ? DividerStyleConstants.DIVIDER_BUTTON_HEIGHT + 'vp' :
                DividerStyleConstants.DIVIDER_BUTTON_WIDTH + 'vp')
              .height(this.dividerParam.isUpDownSplit() ? DividerStyleConstants.DIVIDER_BUTTON_WIDTH + 'vp' :
                DividerStyleConstants.DIVIDER_BUTTON_HEIGHT + 'vp')
              .responseRegion(this.getResponseRegion(DividerStyleConstants.DIVIDER_BUTTON_HOT_WIDTH))
              .mouseResponseRegion(this.getResponseRegion(DividerStyleConstants.DIVIDER_HEIGHT))
              .onTouch((event: TouchEvent) => {
                this.processTouchEvent(event);
              })
              .gesture(GestureGroup(GestureMode.Exclusive,
                PanGesture({ distance: 1 })
                  .onActionStart((event: GestureEvent) => this.onActionStart(event))
                  .onActionUpdate((event: GestureEvent) => this.onActionUpdate(event))
                  .onActionCancel(() => this.onActionCancel())
                  .onActionEnd((event: GestureEvent) => this.onActionEnd(event)),
                TapGesture({ count: 1 })
                  .onAction(() => {
                    this.onDividerTap();
                  })
              ))
              .onHover((isHover: boolean, event: HoverEvent) => {
                this.onDividerHover(isHover, event, this.dividerButtonSession?.session?.persistentId);
              })
              .bindContextMenu(this.isShowSplitMenu, this.splitMenuBuilder, {
                offset:this.getDividerPosition(),
                enableArrow:true,
                arrowOffset:5,
                placement: this.dividerParam.isUpDownSplit() ? Placement.Bottom : Placement.Right,
                onDisappear: () => this.closeSplitMenu(),
                modalMode: ModalMode.TARGET_WINDOW
              })
            }
          }.width('100%')
          .height('100%')
        }
        .width(this.dividerParam.isUpDownSplit() ? DividerStyleConstants.DIVIDER_BUTTON_HOT_HEIGHT :
          DividerStyleConstants.DIVIDER_BUTTON_HOT_WIDTH + 'vp')
        .height(this.dividerParam.isUpDownSplit() ? DividerStyleConstants.DIVIDER_BUTTON_HOT_WIDTH :
          DividerStyleConstants.DIVIDER_BUTTON_HOT_HEIGHT + 'vp')
      }
      .position(this.getDividerPosition())
      .scale({
        x: this.dividerParam?.scaleX,
        y: this.dividerParam?.scaleY,
        centerX: this.getScaleCenterX(),
        centerY: this.getScaleCenterY()
      })
      .translate({
        x: Math.round(vp2px(this.dividerParam.dividerTranslateX)) + 'px',
        y: Math.round(vp2px(this.dividerParam.dividerTranslateY)) + 'px'
      })
      .transition(this.dividerAnimate)
      .opacity(this.dividerParam.dividerOpacity)
      .width(this.dividerParam.isUpDownSplit() ? '100%' : DividerStyleConstants.DIVIDER_BUTTON_HOT_WIDTH + 'vp')
      .height(this.dividerParam.isUpDownSplit() ? DividerStyleConstants.DIVIDER_BUTTON_HOT_WIDTH + 'vp' : '100%')
    }
  }
}
