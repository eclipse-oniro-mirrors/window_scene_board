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
import { ViewType } from '@ohos/frameworkwrapper';
import type { ViewController, ViewArea, ViewCallback } from '@ohos/frameworkwrapper';
import { LogDomain, LogHelper } from '@ohos/basicutils';
import type { PluginInfo } from '@ohos/frameworkwrapper';
import { SCBSceneSessionManager, sSCBOobeManager } from '@ohos/windowscene';
import { SCBKeyboardManager } from '@ohos/windowscene';
import sceneSessionManager from '@ohos.sceneSessionManager';
import { GcController } from '../../memory/GcController';
import { TrimLevel } from '@ohos/frameworkwrapper';

const TAG = 'BaseViewController';
const log: LogHelper = LogHelper.getLogHelper(LogDomain.SCB, TAG);

/**
 * 管理视图生命周期回调，并将视图操作转发给对应的系统场景会话。
 */
export class BaseViewController implements ViewController {
  /**
   * 首次显示时置为 true，隐藏视图时保留该标记。
   */
  created: boolean = false;
  /**
   * 控制器记录的可见状态，用于避免重复分发显示和隐藏回调。
   */
  visible: boolean = false;
  /**
   * 最近缓存的视图区域，独立于会话矩形。
   */
  private area: ViewArea;
  protected viewType: ViewType | string;
  private viewData: PluginInfo;
  protected persistentId: number = 0;
  /**
   * 按注册顺序保存监听器，允许同一实例重复注册。
   */
  private callbackArray: Array<ViewCallback> = new Array<ViewCallback>();
  private screenId: number | undefined;

  /**
   * 创建视图控制器，会话标识可在创建后通过 updateId 设置。
   *
   * @param viewType 内置视图类型或自定义视图标识。
   * @param screenId 查找会话时使用的屏幕标识，可省略。
   */
  constructor(viewType: ViewType | string, screenId?: number) {
    this.viewType = viewType;
    this.screenId = screenId;
    log.showInfo(`screenId: ${this.screenId}, viewType: ${this.viewType}`);
  }

  /**
   * 处理视图区域外的触摸事件，子类可按需重写。
   *
   * @returns 基类返回 false，表示未处理该事件。
   */
  dealTouchOutSide(): boolean {
    log.showInfo('dealTouchOutSide not implement');
    return false;
  }

  /**
   * 按注册顺序向监听器分发内存回收请求。
   *
   * @param level 传递给监听器的回收等级。
   * @param reason 记录在日志中的回收原因。
   */
  onTrimMemory(level: TrimLevel, reason: string): void {
    log.showInfo(`onTrimMemory -> viewType:${this.viewType} id:${this.persistentId}, level:${level}, reason:${reason}`);
    for (const callback of this.callbackArray) {
      callback?.onTrimMemory?.(level);
    }
  }

  /**
   * 追加视图监听器。同一对象注册多次会收到多次通知。
   *
   * @param viewCallback 接收视图生命周期和内存回收事件的监听器。
   */
  registerCallback(viewCallback: ViewCallback): void {
    this.callbackArray.push(viewCallback);
  }

  /**
   * 移除首个匹配的注册项，未找到时直接返回。
   *
   * @param viewCallback 注册时传入的监听器实例。
   */
  unRegisterCallback(viewCallback: ViewCallback): void {
    let index = this.callbackArray.indexOf(viewCallback);
    if (index === -1) {
      return;
    } else {
      this.callbackArray.splice(index, 1);
    }
  }

  /**
   * 更新后续操作使用的会话标识。
   *
   * @param persistentId 当前屏幕上的会话标识。
   */
  updateId(persistentId: number): void {
    this.persistentId = persistentId;
    log.showInfo(`updateId ${this.readableViewType(this.viewType)} persistentId: ${this.persistentId} param: ${persistentId}`);
  }

  /**
   * 读取控制器保存的会话标识。
   *
   * @returns 最近设置的标识，初始值为 0。
   */
  getId(): number {
    return this.persistentId;
  }

  /**
   * 将视图标记为已创建且可见。即使未找到会话，也会通知显示回调。
   *
   * @param isFocusableOnShow 显示时会话能否获得焦点，默认为 true。
   */
  show(isFocusableOnShow = true): void {
    if (this.visible) {
      log.showDebug(`view: ${this.viewType.toString()} has been visible`);
      return;
    }
    if (this.viewType === ViewType.SMART_DOCK_EXT_SCREEN && sSCBOobeManager.isOobeActivated()) {
      log.showInfo('is in oobe, will return');
      return;
    }
    this.visible = true;
    this.created = true;
    let systemSceneSession =
      SCBSceneSessionManager.getInstance().getSystemSceneSessionWithId(this.persistentId, this.screenId);
    if (systemSceneSession) {
      systemSceneSession.setFocusableOnShow(isFocusableOnShow);
      systemSceneSession.setVisibility(true);
      systemSceneSession.processStateChange(sceneSessionManager.SessionState.STATE_FOREGROUND);
      log.showInfo(`systemName: ${systemSceneSession.name} aboutToAppear currRect,left.getPxStr:%{public}s`,
        systemSceneSession.currRect.left.getPxStr());
    }
    this.callbackArray.forEach((item: ViewCallback) => {
      item?.onShow?.();
    });
    GcController.getInstance().clearInterval(this.readableViewType(this.viewType));
    log.showInfo(`show ${this.readableViewType(this.viewType)} persistentId: ${this.persistentId} isFocusableOnShow: ${isFocusableOnShow}, screenId: ${this.screenId}`);
  }

  /**
   * 将会话切至后台并通知隐藏回调。视图已隐藏时不重复通知。
   */
  hide(): void {
    if (!this.visible) {
      log.showDebug(`view: ${this.viewType.toString()} has been invisible`);
      return;
    }
    this.visible = false;
    let systemSceneSession =
      SCBSceneSessionManager.getInstance().getSystemSceneSessionWithId(this.persistentId, this.screenId);
    if (systemSceneSession) {
      systemSceneSession.setVisibility(false);
      systemSceneSession.processStateChange(sceneSessionManager.SessionState.STATE_BACKGROUND);
    }
    this.callbackArray.forEach((item: ViewCallback) => {
      item?.onHide?.();
    });
    log.showInfo(`hide ${this.readableViewType(this.viewType)} persistentId: ${this.persistentId}`);
  }

  /**
   * 停用会话，保留控制器的可见状态和已注册的监听器。
   */
  destroy(): void {
    let systemSceneSession =
      SCBSceneSessionManager.getInstance().getSystemSceneSessionWithId(this.persistentId, this.screenId);
    if (systemSceneSession) {
      systemSceneSession.setActive(false);
    }
    log.showInfo(`destroy ${this.readableViewType(this.viewType)} persistentId: ${this.persistentId}`);
  }

  /**
   * 读取控制器缓存的可见状态，不查询会话。
   *
   * @returns 视图标记为可见时返回 true。
   */
  isShowing(): boolean {
    return this.visible;
  }

  /**
   * 在位置或尺寸发生变化时缓存区域副本。
   *
   * @param area 供 getArea 读取的视图区域。
   */
  updateArea(area: ViewArea): void {
    if (this.area && this.area.left === area.left && this.area.top === area.top &&
      this.area.width === area.width && this.area.height === area.height) {
      return;
    }
    this.area = {
      left: area.left,
      top: area.top,
      width: area.width,
      height: area.height
    };
    log.showInfo(`updateArea: ${this.readableViewType(this.viewType)},left:%{public}d,top:%{public}d,width:%{public}d,height:%{public}d`, this.area.left, this.area.top, this.area.width, this.area.height);
  }

  /**
   * 更新会话矩形，保留控制器缓存的视图区域。
   *
   * @param area 直接传给会话的位置和尺寸。
   */
  updateRect(area: ViewArea): void {
    let systemSceneSession =
      SCBSceneSessionManager.getInstance().getSystemSceneSessionWithId(this.persistentId, this.screenId);
    if (systemSceneSession) {
      log.showInfo(`updateRect: ${this.readableViewType(this.viewType)},area:${JSON.stringify(area)}`);
      systemSceneSession.updateRect(area.left, area.top, area.width, area.height);
    } else {
      log.showInfo(`updateRect faild,systemSceneSession is null ${this.persistentId},${this.screenId}`);
    }
  }

  /**
   * 以像素为单位更新会话矩形，保留控制器缓存的视图区域。
   *
   * @param area 以像素表示的位置和尺寸。
   */
  updateRectInPx(area: ViewArea): void {
    let systemSceneSession = SCBSceneSessionManager.getInstance().getSystemSceneSessionWithId(
      this.persistentId, this.screenId);
    if (systemSceneSession) {
      log.showInfo('updateRectInPx: ${this.readableViewType(this.viewType)},left:%{public}d,top:%{public}d' +
        ',width:%{public}d,height:%{public}d', area.left, area.top, area.width, area.height);
      systemSceneSession.updateRectInPx(area.left, area.top, area.width, area.height);
    }
  }

  /**
   * 读取最近一次通过 updateArea 缓存的区域。
   *
   * @returns 缓存区域的副本，首次更新前各字段均为 0。
   */
  getArea(): ViewArea {
    if (!this.area) {
      return {
        left: 0,
        top: 0,
        width: 0,
        height: 0
      };
    }
    return {
      left: this.area.left,
      top: this.area.top,
      width: this.area.width,
      height: this.area.height,
    };
  }

  /**
   * 保存插件数据的引用。
   *
   * @param data 与当前视图关联的插件数据。
   */
  setViewData(data: PluginInfo): void {
    this.viewData = data;
  }

  /**
   * 读取视图关联的插件数据。
   *
   * @returns 与 setViewData 入参共用同一引用的对象。
   */
  getViewData(): PluginInfo {
    return this.viewData;
  }

  /**
   * 解析日志和回收定时器使用的视图名称。
   *
   * @param viewType 内置视图类型或自定义视图标识。
   * @returns 枚举映射结果，未找到映射时返回原标识。
   */
  readableViewType(viewType: ViewType | string): string {
    return ViewType[viewType] ?? viewType;
  }

  /**
   * 会话存在时设置三轴平移量。
   *
   * @param x 水平方向偏移量。
   * @param y 垂直方向偏移量。
   * @param z 深度方向偏移量。
   */
  setTranslate(x: number, y: number, z: number): void {
    let systemSceneSession =
      SCBSceneSessionManager.getInstance().getSystemSceneSessionWithId(this.persistentId, this.screenId);
    if (systemSceneSession) {
      systemSceneSession.setTranslate(x, y, z);
    }
    log.showInfo(`setTranslate ${ViewType[this.viewType]} persistentId: ${this.persistentId}`);
  }

  /**
   * 会话存在时设置不透明度。
   *
   * @param opacity 直接传给会话的不透明度值。
   */
  setOpacity(opacity: number): void {
    let systemSceneSession =
      SCBSceneSessionManager.getInstance().getSystemSceneSessionWithId(this.persistentId, this.screenId);
    if (systemSceneSession) {
      systemSceneSession.setOpacity(opacity);
    }
    log.showInfo(`setOpacity ${ViewType[this.viewType]} persistentId: ${this.persistentId}`);
  }

  /**
   * 设置会话是否接收触摸事件。
   *
   * @param touchable 为 true 时允许触摸。
   */
  setTouchable(touchable: boolean): void {
    let systemSceneSession =
      SCBSceneSessionManager.getInstance().getSystemSceneSessionWithId(this.persistentId, this.screenId);
    if (systemSceneSession) {
      systemSceneSession.setTouchable(touchable);
    }
    log.showInfo(`setTouchable ${ViewType[this.viewType]} persistentId: ${this.persistentId}`);
  }

  /**
   * 在视图对应的系统场景会话上注册输入法变化监听器。
   *
   * @param callBack 输入法状态变化时调用的回调。
   */
  registerInputMethodChange(callBack: Function): void {
    let systemSceneSession =
      SCBSceneSessionManager.getInstance().getSystemSceneSessionWithId(this.persistentId, this.screenId);
    if (systemSceneSession) {
      systemSceneSession.registerInputMethodChangeListener(callBack);
      log.showInfo('registerInputMethodChange success');
    } else {
      log.showError('registerInputMethodChange fail. systemSceneSession not exist');
    }
  }

  /**
   * 移除当前视图会话上的输入法变化监听器。
   */
  unregisterInputMethodChange(): void {
    let systemSceneSession =
      SCBSceneSessionManager.getInstance().getSystemSceneSessionWithId(this.persistentId, this.screenId);
    if (systemSceneSession) {
      systemSceneSession.unregisterInputMethodChangeListener();
      log.showInfo('unregisterInputMethodChange success');
    } else {
      log.showError('unregisterInputMethodChange fail. systemSceneSession not exist');
    }
  }

  /**
   * 在键盘会话上注册高度变化监听器。
   *
   * @param callBack 键盘高度变化时调用的回调。
   * @returns 找到键盘会话并调用注册接口时返回 true。
   */
  registerInputMethodRectChange(callBack: Function): boolean {
    let systemSceneSession = SCBKeyboardManager.getInstance().getKeyboardSession();
    if (systemSceneSession) {
      systemSceneSession.registerKeyboardHeightChangeCallback(callBack);
      log.showInfo('registerInputMethodRectChange success');
      return true;
    } else {
      log.showError('registerInputMethodRectChange fail. systemSceneSession not exist');
      return false;
    }
  }

  /**
   * 移除键盘会话上的高度变化监听器。
   */
  unregisterInputMethodRectChange(): void {
    let systemSceneSession = SCBKeyboardManager.getInstance().getKeyboardSession();
    if (systemSceneSession) {
      systemSceneSession.unregisterKeyboardHeightChangeCallback();
      log.showInfo('unregisterInputMethodRectChange success');
    } else {
      log.showError('unregisterInputMethodChange fail. systemSceneSession not exist');
    }
  }

  /**
   * 更新当前会话的显示层级。
   *
   * @param zIndex 传给会话的层级值。
   * @param updateKeyguardOccludeState 基类当前未使用此参数。
   */
  setZIndex(zIndex: number, updateKeyguardOccludeState: boolean = true): void {
    log.showInfo(`setZIndex persistentId: ${this.persistentId}, screenId: ${this.screenId}`);
    let systemSceneSession =
      SCBSceneSessionManager.getInstance().getSystemSceneSessionWithId(this.persistentId, this.screenId);
    if (systemSceneSession) {
      systemSceneSession.setZIndex(zIndex);
    } else {
      log.showError('setZIndex fail. systemSceneSession not exist');
    }
  }

  /**
   * 查询当前会话的显示层级。
   *
   * @returns 会话层级，找不到会话时返回 undefined。
   */
  getZIndex(): number | undefined {
    let systemSceneSession =
      SCBSceneSessionManager.getInstance().getSystemSceneSessionWithId(this.persistentId, this.screenId);
    return systemSceneSession?.getZIndex();
  }

  /**
   * 更新会话不透明度，未找到会话时记录警告。
   *
   * @param opacity 直接传给会话的不透明度值。
   */
  updateOpacity(opacity: number): void {
    log.showInfo(`updateOpacity opacity: ${opacity}`);
    let systemSceneSession =
      SCBSceneSessionManager.getInstance().getSystemSceneSessionWithId(this.persistentId, this.screenId);
    if (systemSceneSession) {
      systemSceneSession.setOpacity(opacity);
    } else {
      log.showWarn('updateOpacity fail. systemSceneSession not exist');
    }
  }

  /**
   * 设置会话响应触摸事件的区域。
   *
   * @param responseRegion 触摸热区的矩形列表。
   */
  setResponseRegion(responseRegion: Array<Rectangle>): void {
    let systemSceneSession =
      SCBSceneSessionManager.getInstance().getSystemSceneSessionWithId(this.persistentId, this.screenId);
    if (systemSceneSession) {
      systemSceneSession.setResponseRegion(responseRegion);
    }
  }

  /**
   * 读取与 getId 相同的会话标识。
   *
   * @returns 最近通过 updateId 设置的标识，初始值为 0。
   */
  getPersistentId(): number {
    return this.persistentId;
  }

  /**
   * 获取查找会话时使用的屏幕标识。
   *
   * @returns 构造时传入的屏幕标识，未指定时返回 undefined。
   */
  getScreenId(): number | undefined {
    return this.screenId;
  }
}