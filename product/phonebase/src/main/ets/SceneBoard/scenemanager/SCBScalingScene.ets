/*
 * Copyright (c) 2023 Huawei Device Co., Ltd.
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
import {
  FloatingSceneCommonStyle,
  FloatingScenePortraitStyle,
  SCBFloatingParam,
  SCBSceneContainerSession,
  SCBSceneSessionManager,
  SCBScreenProperty,
  SCBSystemSceneSession,
  SystemSessionInfo,
  windowMgr,
  FocusChangeReason
} from "@ohos/windowscene"
import { SCBDefaultZIndex } from "./SCBScreen";
import sceneSessionManager from '@ohos.sceneSessionManager';
import { SCBFloatManager } from "./multiwindow/SCBFloatManager";
import { MultiWindowConstants } from "./multiwindow/constants/MultiWindowConstants";
import { LogHelper, LogDomain } from "@ohos/basicutils";
import { WindowConstants } from "@ohos/commonconstants";
import curves from '@ohos.curves';

const TAG = 'SCBScalingScene';
const log = LogHelper.getLogHelper(LogDomain.SCB, TAG);
const MINI_FLOAT_DRAG_THRESHOLD_VP = 8;
const FLOAT_MIN_VISIBLE_HEIGHT_VP = 64;
const FLOAT_DELETE_REVEAL_DISTANCE_VP = 280;
const FLOAT_DELETE_HOT_RADIUS_VP = 76;
const FLOAT_DELETE_CENTER_Y_FROM_BOTTOM_VP = 100;
const FLOAT_DELETE_VISIBLE_KEY = 'floatingDeleteVisible';
const FLOAT_DELETE_ACTIVE_KEY = 'floatingDeleteActive';
const FLOAT_DELETE_SCREEN_ID_KEY = 'floatingDeleteScreenId';


// 缩放灵敏度（越小越平滑，推荐 0.6 ~ 0.9）
const SCALE_SENSITIVITY = 0.7;
const FLOATING_SCENE_FOCUSED_SHADOW_COLOR = $r('app.color.floating_scene_focused_shadow_color');
const FLOATING_SCENE_UNFOCUSED_SHADOW_COLOR = $r('app.color.floating_scene_unfocused_shadow_color');
const FLOATING_SCENE_FOCUSED_SHADOW_RADIUS = $r('app.float.floating_scene_focused_shadow_radius');
const FLOATING_SCENE_UNFOCUSED_SHADOW_RADIUS = $r('app.float.floating_scene_unfocused_shadow_radius');
const FLOATING_SCENE_FOCUSED_SHADOW_OFFSET_X = $r('app.float.floating_scene_focused_shadow_offset_x');
const FLOATING_SCENE_UNFOCUSED_SHADOW_OFFSET_X = $r('app.float.floating_scene_unfocused_shadow_offset_x');
const FLOATING_SCENE_FOCUSED_SHADOW_OFFSET_Y = $r('app.float.floating_scene_focused_shadow_offset_y');
const FLOATING_SCENE_UNFOCUSED_SHADOW_OFFSET_Y = $r('app.float.floating_scene_unfocused_shadow_offset_y');
const FLOATING_SCENE_FOCUSED_BORD_COLOR = $r('app.color.ohos_id_color_emphasize');
const FLOATING_SCENE_UNFOCUSED_BORD_COLOR = '#B2B3B3B3';

@Component
export struct SCBScalingScene {
  @ObjectLink sceneContainerSession: SCBSceneContainerSession;
  @Link @Watch('onOrientationChanged') screenProperty: SCBScreenProperty;
  @ObjectLink @Watch('onFloatingParamChanged') floatingParam: SCBFloatingParam;
  private onMiniFloatClickInRecent?: () => void;
  @State baseW: number = px2vp(this.screenProperty.width * FloatingScenePortraitStyle.DEFAULT_WIDTH_RATIO);
  @State baseH: number =
    this.screenProperty.width < this.screenProperty.height ? this.baseW / FloatingScenePortraitStyle.ASPECT_RATIO :
      this.baseW * FloatingScenePortraitStyle.ASPECT_RATIO;
  // windowscene
  private systemSessionInfo: SystemSessionInfo = {
    systemType: sceneSessionManager.SessionType.TYPE_PANEL,
    sceneName: TAG,
    sceneZIndex: SCBDefaultZIndex.SYSTEM_SCENE_PANEL,
    // Keep back events on the application session; this overlay only handles float gestures.
    isFocusable: false,
    isTouchable: true,
    privacyMode: false,
    hitTestMode: HitTestMode.Default,
    sceneType: sceneSessionManager.SceneType.INPUT_SCENE,
    isOverlayScene: true,
    isRotatable: true
  };
  private sysSceneSession: SCBSystemSceneSession = SCBSceneSessionManager.getInstance()
    .requestSystemSceneSession(this.systemSessionInfo, undefined, false, this.screenProperty.screenId)
  // 缩放拖拽相关
  private startX: number = 0;
  private startY: number = 0;
  private oldPosX: number = 0;
  private oldPosY: number = 0;
  private startPosX: number = this.baseW * (1 - FloatingScenePortraitStyle.DEFAULT_WIDTH_RATIO) / 2;
  private startPosY: number = this.baseH * (1 - FloatingScenePortraitStyle.DEFAULT_WIDTH_RATIO) / 2;
  private startTouchX: number = 0;
  private startTouchY: number = 0;
  private startScale: number = 1;
  private scaleCenterX: number | string = '0%';
  private wasMinFloating: boolean = this.floatingParam.isMinFloating;
  private statusBarHeight: number = this.getStatusBarHeight();
  private minScale: number =
    FloatingScenePortraitStyle.ORIGINAL_MIN_WIDTH_RATIO / FloatingScenePortraitStyle.DEFAULT_WIDTH_RATIO;
  private maxScale: number =
    FloatingScenePortraitStyle.ORIGINAL_MAX_WIDTH_RATIO / FloatingScenePortraitStyle.DEFAULT_WIDTH_RATIO;
  private touchRegionType: string = '';
  private miniFloatMoved: boolean = false;
  private miniFloatTouchActive: boolean = false;
  private sysSceneSessionReleased: boolean = false;

  private setDeleteHotspotState(visible: boolean, active: boolean): void {
    AppStorage.setOrCreate<boolean>(FLOAT_DELETE_VISIBLE_KEY, visible);
    AppStorage.setOrCreate<boolean>(FLOAT_DELETE_ACTIVE_KEY, active);
    AppStorage.setOrCreate<number>(FLOAT_DELETE_SCREEN_ID_KEY,
      visible || active ? this.screenProperty.screenId : -1);
  }

  private clearDeleteHotspotState(): void {
    this.setDeleteHotspotState(false, false);
  }

  private updateDeleteHotspot(touchX: number, touchY: number): void {
    const screenWidthVp = px2vp(this.screenProperty.width);
    const screenHeightVp = px2vp(this.screenProperty.height);
    const centerX = screenWidthVp / 2;
    const centerY = screenHeightVp - FLOAT_DELETE_CENTER_Y_FROM_BOTTOM_VP;
    const distance = Math.sqrt(Math.pow(touchX - centerX, 2) + Math.pow(touchY - centerY, 2));
    const visible = touchY >= screenHeightVp - FLOAT_DELETE_REVEAL_DISTANCE_VP &&
      Math.abs(touchX - centerX) <= FLOAT_DELETE_REVEAL_DISTANCE_VP;
    this.setDeleteHotspotState(visible, visible && distance <= FLOAT_DELETE_HOT_RADIUS_VP);
  }

  private onSessionFocusedChange = (isFocused: boolean): void => {
    this.floatingParam.isFocused = isFocused;
  }

  aboutToAppear(): void {
    const primarySession = this.sceneContainerSession.primarySession;
    this.floatingParam.isFocused = primarySession?.isFocused ?? false;
    primarySession?.registerSessionFocusedChangeCallback(this.onSessionFocusedChange);
  }

  aboutToDisappear(): void {
    this.sceneContainerSession.primarySession?.unRegisterSessionFocusedChangeCallback();
    this.clearDeleteHotspotState();
    if (this.sysSceneSessionReleased) {
      return;
    }
    this.sysSceneSessionReleased = true;
    SCBSceneSessionManager.getInstance().requestSystemSceneSessionDestruction(
      this.sysSceneSession, this.screenProperty.screenId);
  }

  private updateDragFullHotspot(posY: number): void {
    const inHotspot = posY <= this.statusBarHeight;
    if (this.floatingParam.isInFullHotspot !== inHotspot) {
      this.floatingParam.isInFullHotspot = inHotspot;
    }
  }

  private snapPosYIfBelowStatusBar(): void {
    if (this.oldPosY < this.statusBarHeight) {
      this.oldPosY = this.statusBarHeight;
      this.sceneContainerSession.needRenderPos.setPosY(this.oldPosY);
    }
  }

  private snapPosYIfBelowScreenBottom(onFinish?: () => void): void {
    const screenHeightVp = px2vp(this.screenProperty.height);
    const currentPosY = this.sceneContainerSession.needRenderPos.posY;
    if (screenHeightVp - currentPosY >= FLOAT_MIN_VISIBLE_HEIGHT_VP) {
      onFinish?.();
      return;
    }
    const targetPosY = screenHeightVp - FLOAT_MIN_VISIBLE_HEIGHT_VP;
    animateTo({
      curve: curves.springMotion(0.4, 0.8),
      onFinish: () => {
        this.oldPosY = targetPosY;
        onFinish?.();
      }
    }, () => {
      this.oldPosY = targetPosY;
      this.sceneContainerSession.needRenderPos.setPosY(targetPosY);
    });
  }

  private clearFullHotspotState(): void {
    this.floatingParam.isInFullHotspot = false;
  }

  private tryReleaseToFullOnDragEnd(): boolean {
    if (!this.floatingParam.isInFullHotspot) {
      return false;
    }
    return SCBFloatManager.getInstance().tryDragToFullOnRelease(this.sceneContainerSession);
  }

  private tryReleaseToEdgeDockOnDragEnd(): boolean {
    return SCBFloatManager.getInstance().tryDockToEdgeOnRelease(this.sceneContainerSession);
  }

  private requestFloatingSessionFocus(): void {
    const primarySession = this.sceneContainerSession.primarySession;
    if (!primarySession || primarySession.isFocused) {
      return;
    }
    SCBSceneSessionManager.getInstance().requestFocus(primarySession.session.persistentId, false,
      FocusChangeReason.FLOATING_SCENE);
  }

  private handleDrag = (event: TouchEvent) => {
    if (this.floatingParam.isFloatEdgeDrag || this.floatingParam.isEdgeBarRestoring) {
      return;
    }
    const touchX = event.touches[0].displayX;
    const touchY = event.touches[0].displayY;

    switch (event.type) {
      case TouchType.Down:
        this.requestFloatingSessionFocus();
        this.startX = touchX;
        this.startY = touchY;
        this.startPosX = this.sceneContainerSession.needRenderPos.posX;
        this.startPosY = this.sceneContainerSession.needRenderPos.posY;
        this.floatingParam.isFloatDragging = true;
        this.clearDeleteHotspotState();
        break;

      case TouchType.Move:
        if (this.floatingParam.isFloatDragging) {
          const deltaX = touchX - this.startX;
          const deltaY = touchY - this.startY;
          this.oldPosX = this.startPosX + deltaX;
          this.oldPosY = this.startPosY + deltaY;
          this.sceneContainerSession.needRenderPos.setPosX(this.oldPosX);
          this.sceneContainerSession.needRenderPos.setPosY(this.oldPosY);
          this.updateDragFullHotspot(this.oldPosY);
          this.updateDeleteHotspot(touchX, touchY);
        }
        break;

      case TouchType.Up:
      case TouchType.Cancel:
        if (event.type === TouchType.Up && AppStorage.get<boolean>(FLOAT_DELETE_ACTIVE_KEY) === true) {
          this.floatingParam.isFloatDragging = false;
          this.clearDeleteHotspotState();
          this.exitApp();
          return;
        }
        this.floatingParam.isFloatDragging = false;
        this.clearDeleteHotspotState();
        if (!this.tryReleaseToFullOnDragEnd() && !this.tryReleaseToEdgeDockOnDragEnd()) {
          this.snapPosYIfBelowStatusBar();
          this.snapPosYIfBelowScreenBottom();
          this.clearFullHotspotState();
        }
        break;
    }
  }
  private handleScale = (event: TouchEvent) => {
    if (this.floatingParam.isFloatDragging || this.floatingParam.isEdgeBarRestoring) {
      return;
    }
    // 键盘拉起期间禁止手动调节浮窗大小（边缘缩放）
    if (SCBFloatManager.getInstance().isFloatResizeBlockedByKeyboard()) {
      if (event.type === TouchType.Down) {
        log.showInfo('handleScale blocked by keyboard avoid');
      }
      return;
    }
    const touchX = event.touches[0].displayX;
    const touchY = event.touches[0].displayY;

    switch (event.type) {
      case TouchType.Down: {
        this.requestFloatingSessionFocus();
        this.clearDeleteHotspotState();
        this.floatingParam.isFloatEdgeDrag = true;
        this.startTouchX = touchX;
        this.startTouchY = touchY;
        this.startScale = this.sceneContainerSession.needRenderScale.scaleX;
        this.startPosX = this.sceneContainerSession.needRenderPos.posX;
        const layoutW = this.getClipLayoutW();
        const layoutH = this.getClipLayoutH();
        const localX = event.touches[0].x;
        const localY = event.touches[0].y;
        const hotInner = FloatingSceneCommonStyle.DRAG_HOT_WIDTH_INNER;
        // 与 getResponseRegion 左/底/右条带一致，避免旋转后展开时局部坐标与 clip 宽高压缩错位
        if (localY >= layoutH - hotInner) {
          this.touchRegionType = 'B';
        } else if (localX >= layoutW - hotInner) {
          this.touchRegionType = 'C';
        } else {
          this.touchRegionType = 'A';
        }
        this.sceneContainerSession.needRenderScale.centerX = this.scaleCenterX;
        break;
      }

      case TouchType.Move: {
        if (!this.floatingParam.isFloatEdgeDrag || this.touchRegionType === '') {
          return;
        }
        const layoutW = this.getClipLayoutW();
        const layoutH = this.getClipLayoutH();
        const deltaX = touchX - this.startTouchX;
        const deltaY = touchY - this.startTouchY;
        let scaleDelta = 0;
        if (this.touchRegionType === 'A') {
          scaleDelta = -deltaX / layoutW;
        } else if (this.touchRegionType === 'B') {
          scaleDelta = deltaY / layoutH;
        } else if (this.touchRegionType === 'C') {
          scaleDelta = deltaX / layoutW;
        }
        let newScale = this.startScale + scaleDelta * SCALE_SENSITIVITY;
        // 限制缩放范围
        newScale = Math.max(this.minScale, Math.min(this.maxScale, newScale));

        // 计算需要补充的位移
        let offsetX = 0;
        if (this.touchRegionType === 'A') {
          offsetX = layoutW * (this.startScale - newScale);
        } else if (this.touchRegionType === 'B') {
          offsetX = layoutW * (this.startScale - newScale) / 2;
        } else if (this.touchRegionType === 'C') {
          offsetX = 0;
        }
        this.sceneContainerSession.needRenderScale.setScaleX(newScale);
        this.sceneContainerSession.needRenderScale.setScaleY(newScale);
        this.oldPosX = this.startPosX + offsetX;
        this.sceneContainerSession.needRenderPos.setPosX(this.oldPosX);
        break;
      }

      case TouchType.Up:
      case TouchType.Cancel: {
        this.floatingParam.isFloatEdgeDrag = false;
        this.touchRegionType = '';
        break;
      }
    }
  }
  private oldOrientation: number = this.screenProperty.rotation;
  private orientationTimer: number = -1;

  private onOrientationChanged() {
    let rotation = this.screenProperty.rotation;
    if (this.oldOrientation === rotation) {
      return;
    }
    if(Math.abs(this.oldOrientation - rotation) === 180) {
      this.oldOrientation = rotation;
      return;
    }
    log.showInfo('onOrientationChanged, rotation: ' + rotation);
    // debounce 处理，因为有时会短时间内多次回调。
    if (this.orientationTimer !== -1) {
      clearTimeout(this.orientationTimer);
    }
    this.orientationTimer = setTimeout(() => {
      this.onOrientation();
      this.orientationTimer = -1;
    }, 100);
    this.oldOrientation = rotation;
  }

  private onFloatingParamChanged(): void {
    if (this.wasMinFloating && !this.floatingParam.isMinFloating) {
      this.syncFloatOverlayLayout();
    }
    this.wasMinFloating = this.floatingParam.isMinFloating;
  }

  /** 与 SCBSceneContainer.scale 一致：floatingParam.scale × needRenderScale */
  private getMiniFloatVisualScale(): number {
    const ratio = (this.floatingParam.needFloatScale && this.floatingParam.scale > 0) ?
      this.floatingParam.scale : 1;
    return ratio * this.sceneContainerSession.needRenderScale.scaleX;
  }

  private isTouchInMiniFloatVisual(touchX: number, touchY: number): boolean {
    const posX = this.sceneContainerSession.needRenderPos.posX;
    const posY = this.sceneContainerSession.needRenderPos.posY;
    const clipW = this.getClipLayoutW();
    const clipH = this.getClipLayoutH();
    const visualScale = this.getMiniFloatVisualScale();
    const visualW = clipW * visualScale;
    const visualH = clipH * visualScale;
    return touchX >= posX && touchX <= posX + visualW &&
      touchY >= posY && touchY <= posY + visualH;
  }

  /** 悬浮窗 overlay 尺寸与 clip 对齐，避免 WMS session 仍为小窗/旋转互换尺寸导致右/底热区失效 */
  private syncFloatOverlayLayout(): void {
    this.baseW = this.getClipLayoutW();
    this.baseH = this.getClipLayoutH();
    const wPx = this.sceneContainerSession.needRenderClip.clipWidth.getPx();
    const hPx = this.sceneContainerSession.needRenderClip.clipHeight.getPx();
    this.sysSceneSession.updateRectInPx(0, 0, wPx, hPx);
  }

  private onOrientation() {
    if (this.floatingParam.isMinFloating &&
      SCBFloatManager.getInstance().isMiniFloatEntering(this.sceneContainerSession)) {
      // mini 的 clip 与默认落位由 SCBFloatManager 按新屏统一重算，避免旧坐标互换覆盖入场布局。
      this.syncFloatOverlayLayout();
      return;
    }
    this.syncFloatOverlayLayout();
    const statusBarHeight = this.getStatusBarHeight();
    if (this.oldPosY === 0 && this.oldPosX === 0) {
      this.sceneContainerSession.needRenderPos.setPosX(this.startPosY);
      this.sceneContainerSession.needRenderPos.setPosY(this.startPosX);
    } else if (this.oldPosY < statusBarHeight || this.oldPosX < statusBarHeight || this.oldPosY > this.baseH || this.oldPosX > this.baseW / 2) {
      // 防止旋转后无法点击关闭或移动，在超界后归位到初始位置。
      this.startPosX = this.baseW * (1 - FloatingScenePortraitStyle.DEFAULT_WIDTH_RATIO) / 2;
      this.startPosY = this.baseH * (1 - FloatingScenePortraitStyle.DEFAULT_WIDTH_RATIO) / 2;
      this.sceneContainerSession.needRenderPos.setPosX(this.startPosX);
      this.sceneContainerSession.needRenderPos.setPosY(this.startPosY);
    } else {
      this.sceneContainerSession.needRenderPos.setPosX(this.oldPosY);
      this.sceneContainerSession.needRenderPos.setPosY(this.oldPosX);
    }
  }

  private getStatusBarHeight(): number {
    let statusBarH: number = px2vp(windowMgr.getWindowPosition(WindowConstants.WINDOW_NAME_STATUS_BAR).height);
    if (statusBarH !== 0) {
      statusBarH++;
    }
    return Math.ceil(statusBarH);
  }

  private exitApp() {
    SCBFloatManager.getInstance().exitFloatWithAnimator(this.sceneContainerSession);
  }

  private expandToFull = (): void => {
    SCBFloatManager.getInstance().expandFloatToFull(this.sceneContainerSession, false);
  }

  private minimizeToEdgeBar = (): void => {
    SCBFloatManager.getInstance().minimizeFloatToEdgeBar(this.sceneContainerSession);
  }

  /** 小窗 overlay 与 clip 同尺寸；外层容器已 scale，勿再乘 miniScale */
  private getMiniFloatResponseRegion(onWindow: boolean): Rectangle[] {
    const clipW = this.sceneContainerSession.needRenderClip.clipWidth.getVp();
    const clipH = this.sceneContainerSession.needRenderClip.clipHeight.getVp();
    const rect: Rectangle = {
      x: 0,
      y: 0,
      width: onWindow ? vp2px(clipW) : clipW,
      height: onWindow ? vp2px(clipH) : clipH
    };
    return [rect];
  }

  private expandMiniFloat = (): void => {
    SCBFloatManager.getInstance().expandMiniFloatToFloat(this.sceneContainerSession);
  }

  /** 小窗双击：复用悬浮窗标题栏最大化的全屏流程。 */
  private expandMiniFloatToFull = (): void => {
    SCBFloatManager.getInstance().expandFloatToFull(this.sceneContainerSession, false);
  }

  private handleMiniFloatSingleTap = (): void => {
    if (this.sceneContainerSession.needRenderShowInRecent.showInRecent && this.onMiniFloatClickInRecent) {
      this.onMiniFloatClickInRecent();
      return;
    }
    if (this.floatingParam.isMinFloating) {
      this.expandMiniFloat();
    }
  }

  private handleMiniFloatDoubleTap = (): void => {
    if (this.floatingParam.isMinFloating) {
      this.expandMiniFloatToFull();
    }
  }

  /** 小窗拖动由 TouchEvent 处理，单击/双击由并行手势组合处理。 */
  private handleMiniFloatTouch = (event: TouchEvent) => {
    if (this.floatingParam.isEdgeBarRestoring) {
      return;
    }
    const touchX = event.touches[0].displayX;
    const touchY = event.touches[0].displayY;

    switch (event.type) {
      case TouchType.Down:
        if (!this.isTouchInMiniFloatVisual(touchX, touchY)) {
          this.miniFloatTouchActive = false;
          return;
        }
        this.miniFloatTouchActive = true;
        this.startX = touchX;
        this.startY = touchY;
        this.startPosX = this.sceneContainerSession.needRenderPos.posX;
        this.startPosY = this.sceneContainerSession.needRenderPos.posY;
        this.miniFloatMoved = false;
        this.clearDeleteHotspotState();
        break;

      case TouchType.Move: {
        if (!this.miniFloatTouchActive) {
          return;
        }
        const deltaX = touchX - this.startX;
        const deltaY = touchY - this.startY;
        if (Math.abs(deltaX) > MINI_FLOAT_DRAG_THRESHOLD_VP || Math.abs(deltaY) > MINI_FLOAT_DRAG_THRESHOLD_VP) {
          this.miniFloatMoved = true;
        }
        this.oldPosX = this.startPosX + deltaX;
        this.oldPosY = this.startPosY + deltaY;
        this.sceneContainerSession.needRenderPos.setPosX(this.oldPosX);
        this.sceneContainerSession.needRenderPos.setPosY(this.oldPosY);
        this.updateDragFullHotspot(this.oldPosY);
        this.updateDeleteHotspot(touchX, touchY);
        SCBFloatManager.getInstance().syncMiniFloatPosition(this.sceneContainerSession);
        break;
      }

      case TouchType.Up:
      case TouchType.Cancel:
        if (!this.miniFloatTouchActive) {
          return;
        }
        this.miniFloatTouchActive = false;
        if (event.type === TouchType.Up && AppStorage.get<boolean>(FLOAT_DELETE_ACTIVE_KEY) === true) {
          this.clearDeleteHotspotState();
          this.exitApp();
          return;
        }
        this.clearDeleteHotspotState();
        if (this.tryReleaseToFullOnDragEnd()) {
          break;
        }
        if (this.miniFloatMoved && this.tryReleaseToEdgeDockOnDragEnd()) {
          this.clearFullHotspotState();
          break;
        }
        if (this.miniFloatMoved) {
          this.snapPosYIfBelowStatusBar();
          this.snapPosYIfBelowScreenBottom(() => {
            SCBFloatManager.getInstance().syncMiniFloatPosition(this.sceneContainerSession);
          });
        }
        this.clearFullHotspotState();
        break;
    }
  }

  private getClipLayoutW(): number {
    return this.sceneContainerSession.needRenderClip.clipWidth.getVp();
  }

  private getClipLayoutH(): number {
    return this.sceneContainerSession.needRenderClip.clipHeight.getVp();
  }

  private getTitleBarTouchHeightVp(): number {
    return MultiWindowConstants.FLOAT_TITLE_BAR_TOUCH_HEIGHT_VP;
  }

  private getWindowSceneResponseRegion(onWindow: boolean): Rectangle[] {
    let tmp: Rectangle = {
      x: 0,
      y: 0,
      width: vp2px(this.getClipLayoutW()),
      height: vp2px(this.getTitleBarTouchHeightVp())
    }
    let result: Rectangle[] = this.getResponseRegion(onWindow)
    result.push(tmp);
    return result;

  }

  private getResponseRegion(onWindow: boolean = false): Rectangle[] {
    const layoutW = this.getClipLayoutW();
    const layoutH = this.getClipLayoutH();
    let regionPosY = this.getTitleBarTouchHeightVp() / FloatingScenePortraitStyle.DEFAULT_WIDTH_RATIO;
    let leftRegion: Rectangle = {
      x: -FloatingSceneCommonStyle.DRAG_HOT_WIDTH_OUTER,
      y: regionPosY,
      width: FloatingSceneCommonStyle.DRAG_HOT_WIDTH_OUTER + FloatingSceneCommonStyle.DRAG_HOT_WIDTH_INNER,
      height: layoutH - regionPosY
    }
    let bottomRegion: Rectangle = {
      x: -FloatingSceneCommonStyle.DRAG_HOT_WIDTH_OUTER,
      y: layoutH - FloatingSceneCommonStyle.DRAG_HOT_WIDTH_INNER,
      width: layoutW + FloatingSceneCommonStyle.DRAG_HOT_WIDTH_OUTER * 2,
      height: FloatingSceneCommonStyle.DRAG_HOT_WIDTH_INNER + FloatingSceneCommonStyle.DRAG_HOT_WIDTH_OUTER
    }
    let rightRegion: Rectangle = {
      x: layoutW - FloatingSceneCommonStyle.DRAG_HOT_WIDTH_INNER,
      y: regionPosY,
      width: FloatingSceneCommonStyle.DRAG_HOT_WIDTH_INNER + FloatingSceneCommonStyle.DRAG_HOT_WIDTH_OUTER,
      height: layoutH - regionPosY
    }
    return [leftRegion, bottomRegion, rightRegion].map((rect) => {
      if (onWindow) {
        let newRect: Rectangle = {
          x: vp2px(rect.x as number),
          y: vp2px(rect.y as number),
          width: vp2px(rect.width as number),
          height: vp2px(rect.height as number)
        }
        return newRect;
      } else {
        return rect;
      }
    })
  }

  @Builder
  buildDragPoint(w: number = 6) {
    Blank()
      .backgroundColor(this.floatingParam.isFocused ? FLOATING_SCENE_FOCUSED_BORD_COLOR :
        FLOATING_SCENE_UNFOCUSED_BORD_COLOR)
      .width(w)
      .height(6)
      .borderRadius(3)
  }

  @Builder
  buildTitleBarSideButton(icon: Resource, onTap: () => void) {
    Stack({ alignContent: Alignment.Center }) {
      Image(icon)
        .width(24)
        .aspectRatio(1)
    }
    .width(MultiWindowConstants.FLOAT_TITLE_SIDE_BTN_TOUCH_SIZE_VP)
    .height(MultiWindowConstants.FLOAT_TITLE_BAR_TOUCH_HEIGHT_VP)
    .onClick(onTap)
  }

  @Builder
  buildEdgeBarOverlay() {
    Stack()
      .width('100%')
      .height('100%')
      .hitTestBehavior(HitTestMode.None)
  }

  @Builder
  buildMiniFloatOverlay() {
    Stack({ alignContent: Alignment.TopStart }) {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor(Color.Transparent)
    }
    .width('100%')
    .height('100%')
    .responseRegion(this.getMiniFloatResponseRegion(false))
    .onTouch(this.handleMiniFloatTouch)
    // 与拖动 TouchEvent 并行识别；单击和双击互斥，避免双击重复触发单击。
    .parallelGesture(
      GestureGroup(GestureMode.Exclusive,
        TapGesture({ count: 2, distanceThreshold: MINI_FLOAT_DRAG_THRESHOLD_VP })
          .onAction(this.handleMiniFloatDoubleTap),
        TapGesture({ count: 1, distanceThreshold: MINI_FLOAT_DRAG_THRESHOLD_VP })
          .onAction(this.handleMiniFloatSingleTap)
      )
    )
  }

  build() {
    WindowScene(this.sysSceneSession.session.persistentId) {
      if (this.sceneContainerSession.needRenderShowInRecent.showInRecent) {
        // 多任务卡片态由 RecentEventView 统一接管点击、删除和锁定手势。
        this.buildEdgeBarOverlay()
      } else if (this.floatingParam.isMinimized) {
        this.buildEdgeBarOverlay()
      } else if (this.floatingParam.isMinFloating) {
        this.buildMiniFloatOverlay()
      } else {
        Stack({ alignContent: Alignment.Top }) {
          Row() {
            Row({ space: 0 }) {
              this.buildTitleBarSideButton($r('app.media.ic_muti_window_maximize'), () => {
                this.expandToFull();
              })
              this.buildTitleBarSideButton($r('app.media.ic_muti_window_minimize'), () => {
                this.minimizeToEdgeBar();
              })
            }

            Row({ space: 4 }) {
              this.buildDragPoint()
              this.buildDragPoint(16)
              this.buildDragPoint()
            }
            .alignItems(VerticalAlign.Center)
            .justifyContent(FlexAlign.Center)
            .width(MultiWindowConstants.FLOAT_TITLE_DRAG_TOUCH_WIDTH_VP)
            .height(MultiWindowConstants.FLOAT_TITLE_BAR_TOUCH_HEIGHT_VP)
            .onTouch(this.handleDrag)

            this.buildTitleBarSideButton($r('app.media.ic_public_cancel_filled'), () => {
              this.exitApp();
            })
          }
          .width('100%')
          .height(MultiWindowConstants.FLOAT_TITLE_BAR_TOUCH_HEIGHT_VP)
          .justifyContent(FlexAlign.SpaceBetween)
          .alignItems(VerticalAlign.Center)
        }
        .height('100%')
        .width('100%')
        .responseRegion(this.getResponseRegion())
        .borderWidth(2)
        .borderColor(this.floatingParam.isFloatEdgeDrag ? FLOATING_SCENE_FOCUSED_BORD_COLOR :
          FLOATING_SCENE_UNFOCUSED_BORD_COLOR)
        .borderRadius(this.sceneContainerSession.needRenderBorderRadius)
        .shadow({
          color: this.floatingParam.isFloatEdgeDrag ? FLOATING_SCENE_FOCUSED_SHADOW_COLOR :
            FLOATING_SCENE_UNFOCUSED_SHADOW_COLOR,
          radius: this.floatingParam.isFloatEdgeDrag ? FLOATING_SCENE_FOCUSED_SHADOW_RADIUS :
            FLOATING_SCENE_UNFOCUSED_SHADOW_RADIUS,
          offsetX: this.floatingParam.isFloatEdgeDrag ? FLOATING_SCENE_FOCUSED_SHADOW_OFFSET_X :
            FLOATING_SCENE_UNFOCUSED_SHADOW_OFFSET_X,
          offsetY: this.floatingParam.isFloatEdgeDrag ? FLOATING_SCENE_FOCUSED_SHADOW_OFFSET_Y :
            FLOATING_SCENE_UNFOCUSED_SHADOW_OFFSET_Y
        })
        .onTouch(this.handleScale)
      }
    }
    .id(`session${this.sysSceneSession.session.persistentId}`)
    .width(this.getClipLayoutW())
    .height(this.getClipLayoutH())
    .responseRegion(this.floatingParam.isMinFloating ? this.getMiniFloatResponseRegion(true) :
      this.getWindowSceneResponseRegion(true))
    .hitTestBehavior(HitTestMode.None)
  }
}
