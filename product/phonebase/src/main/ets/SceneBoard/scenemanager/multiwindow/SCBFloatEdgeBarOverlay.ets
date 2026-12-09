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

import { SCBScreenProperty } from '@ohos/windowscene';
import { SCBConstants } from '@ohos/commonconstants';
import { SCBFloatManager } from './SCBFloatManager';
import { MultiWindowConstants } from './constants/MultiWindowConstants';
import { FloatEdgeBarLayoutUtil } from './FloatEdgeBarLayoutUtil';
import { FloatEdgeBarTouchState } from './FloatEdgeBarScreenState';

/**
 * 贴边边栏唯一 UI（SCBScreen z=4104，屏幕坐标）
 * 视觉与点击同层，由 SCBFloatManager.publishEdgeBarState 驱动
 */
@Component
export struct SCBFloatEdgeBarTouchOverlay {
  @ObjectLink @Watch('onScreenPropChanged') screenProp: SCBScreenProperty;
  persistentId: number = 0;
  /** 由 manager listener 写入，ForEach 数据源 */
  @State private barList: FloatEdgeBarTouchState[] = [];
  /** 垂直拖动中的边栏 */
  @State private draggingContainerId: number = -1;
  @State private dragCurrentY: number = 0;
  private dragOriginY: number = 0;
  /** AppStorage 兜底刷新（与 listener 双通道） */
  @StorageProp(MultiWindowConstants.FLOAT_EDGE_BAR_REFRESH_KEY) @Watch('onRefreshTickChanged') refreshTick: number = 0;
  @StorageProp(SCBConstants.FLOAT_EDGE_BAR_VISIBLE_KEY) private isFloatEdgeBarVisible: boolean = true;

  private onEdgeBarRefresh: () => void = (): void => {
    this.reloadBarList();
  };

  aboutToAppear(): void {
    SCBFloatManager.getInstance().bindFloatEdgeBarSystemSession(this.persistentId, this.screenProp.screenId);
    SCBFloatManager.getInstance().registerEdgeBarRefreshListener(this.screenProp.screenId, this.onEdgeBarRefresh);
    this.reloadBarList();
    SCBFloatManager.getInstance().publishEdgeBarState(this.screenProp);
  }

  aboutToDisappear(): void {
    SCBFloatManager.getInstance().unregisterEdgeBarRefreshListener(this.screenProp.screenId, this.onEdgeBarRefresh);
  }

  private onRefreshTickChanged(): void {
    this.reloadBarList();
  }

  private onScreenPropChanged(): void {
    SCBFloatManager.getInstance().onScreenRotation(this.screenProp);
  }

  private reloadBarList(): void {
    this.barList = SCBFloatManager.getInstance().getEdgeBarTouchStates(this.screenProp.screenId);
  }

  private restoreBar(bar: FloatEdgeBarTouchState): void {
    SCBFloatManager.getInstance().restoreFromEdgeBarByContainerId(bar.containerId, this.screenProp);
  }

  private getBarDisplayY(bar: FloatEdgeBarTouchState): number {
    if (this.draggingContainerId === bar.containerId) {
      return this.dragCurrentY;
    }
    return bar.posY;
  }

  private clampDragY(originY: number, offsetY: number): number {
    return FloatEdgeBarLayoutUtil.clampBarPosY(originY + offsetY, this.screenProp,
      SCBFloatManager.getInstance().getStatusBarHeightVp());
  }

  private onEdgeBarPanStart(bar: FloatEdgeBarTouchState): void {
    this.draggingContainerId = bar.containerId;
    this.dragOriginY = bar.posY;
    this.dragCurrentY = bar.posY;
  }

  private onEdgeBarPanUpdate(bar: FloatEdgeBarTouchState, offsetY: number): void {
    this.dragCurrentY = this.clampDragY(this.dragOriginY, offsetY);
    SCBFloatManager.getInstance().previewEdgeBarPosY(bar.containerId, this.dragCurrentY, this.screenProp);
  }

  private onEdgeBarPanEnd(bar: FloatEdgeBarTouchState, offsetY: number): void {
    SCBFloatManager.getInstance().moveEdgeBarByContainerId(bar.containerId,
      this.clampDragY(this.dragOriginY, offsetY), this.screenProp);
    this.draggingContainerId = -1;
  }

  @Builder
  buildBarItem(bar: FloatEdgeBarTouchState) {
    Stack({ alignContent: Alignment.Center }) {
      Column()
        .width(MultiWindowConstants.FLOAT_EDGE_BAR_WIDTH_VP)
        .height(MultiWindowConstants.FLOAT_EDGE_BAR_HEIGHT_VP)
        .backgroundColor(MultiWindowConstants.FLOAT_EDGE_BAR_BG_COLOR)
        .linearGradient({
          angle: 180,
          colors: [
            [MultiWindowConstants.FLOAT_EDGE_BAR_GRADIENT_START, 0],
            [MultiWindowConstants.FLOAT_EDGE_BAR_GRADIENT_END, 1]
          ]
        })
        .borderRadius(MultiWindowConstants.FLOAT_EDGE_BAR_BORDER_RADIUS)
        .border({
          width: 1,
          color: MultiWindowConstants.FLOAT_EDGE_BAR_BORDER_COLOR
        })
        .shadow({
          radius: 6,
          color: 'rgba(0, 0, 0, 0.08)',
          offsetX: 0,
          offsetY: 1
        })
    }
    .width(FloatEdgeBarLayoutUtil.getTouchStackWidth())
    .height(MultiWindowConstants.FLOAT_EDGE_BAR_HEIGHT_VP)
    .padding({
      left: FloatEdgeBarLayoutUtil.getTouchPaddingLeft(bar.dockSide),
      right: FloatEdgeBarLayoutUtil.getTouchPaddingRight(bar.dockSide)
    })
    .position({
      x: FloatEdgeBarLayoutUtil.getBarPosX(bar.dockSide, this.screenProp),
      y: this.getBarDisplayY(bar)
    })
    .hitTestBehavior(HitTestMode.Block)
    .gesture(
      GestureGroup(GestureMode.Exclusive,
        TapGesture({ count: 1 })
          .onAction(() => {
            this.restoreBar(bar);
          }),
        PanGesture({
          direction: PanDirection.Vertical,
          distance: MultiWindowConstants.FLOAT_EDGE_BAR_PAN_DISTANCE_VP
        })
          .onActionStart(() => {
            this.onEdgeBarPanStart(bar);
          })
          .onActionUpdate((event: GestureEvent) => {
            this.onEdgeBarPanUpdate(bar, event.offsetY);
          })
          .onActionEnd((event: GestureEvent) => {
            this.onEdgeBarPanEnd(bar, event.offsetY);
          })
          .onActionCancel(() => {
            this.onEdgeBarPanEnd(bar, 0);
          })
      )
    )
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      ForEach(this.barList, (bar: FloatEdgeBarTouchState) => {
        this.buildBarItem(bar)
      }, (bar: FloatEdgeBarTouchState) => `${bar.containerId}_${bar.dockSide}_${bar.posY}`)
    }
    .width('100%')
    .height('100%')
    .visibility(this.isFloatEdgeBarVisible ? Visibility.Visible : Visibility.Hidden)
    .hitTestBehavior(this.isFloatEdgeBarVisible && this.barList.length > 0 ?
      HitTestMode.Transparent : HitTestMode.None)
  }
}
