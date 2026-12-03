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

import { LogDomain, LogHelper } from '@ohos/basicutils';
import { SCBWindowSceneConfig } from '@ohos/frameworkwrapper';
import { SCBConstants } from '@ohos/commonconstants';
import { rpc } from '@kit.IPCKit';
import { abilityAccessCtrl, bundleManager, Permissions } from '@kit.AbilityKit';
import { QuickBarConnectEvent, QuickBarServiceManager } from './QuickBarServiceManager';
import { ErrorCode } from '../utils/DockMenuTaskUtils';
import { PcDockHiSysEventMgr } from '../manager/PcDockHiSysEventMgr';

const TAG = 'QuickBarServiceStub';
const log: LogHelper = LogHelper.getLogHelper(LogDomain.SYS_UI, TAG);
const CHECK_TAG = 'PCService_QuickBarManager';
// 快捷栏图标/进度接口所需权限，需与 kit 侧 d.ets 声明保持一致
const PERMISSION_SET_ABILITY_INSTANCE_INFO: Permissions =
  'ohos.permission.SET_ABILITY_INSTANCE_INFO' as Permissions;

export class QuickBarStub extends rpc.RemoteObject {
  constructor(des: string) {
    super(des);
  }

  async onRemoteMessageRequest(
    code: number,
    data: rpc.MessageSequence,
    reply: rpc.MessageSequence,
    options: rpc.MessageOption
  ): Promise<boolean> {
    const uiType = SCBWindowSceneConfig.getInstance().windowSceneConfig?.uiType;
    if (uiType === SCBConstants.UITYPE_PHONE) {
      return false;
    }
    try {
      let callingSlot: number = rpc.IPCSkeleton.getCallingTokenId();
      let callingP: number = rpc.IPCSkeleton.getCallingPid();
      let callingUid: number = rpc.IPCSkeleton.getCallingUid();
      let bundleName: string = bundleManager.getBundleNameByUidSync(callingUid);
      if (data.readInterfaceToken() !== CHECK_TAG) {
        log.showWarn('onRemoteMessageRequest unknown request');
        return false;
      }
      log.showInfo(`onRemoteMessageRequest action ${code}, bundleName: ${bundleName},` +
        ` who calls: ${callingP}, slot: ${callingSlot}, isAsync: ${options.isAsync()}`);
      switch (code) {
        case QuickBarConnectEvent.GET_CUSTOM_CATEGORIES:
          await this.getCustomCategories(bundleName, reply);
          break;
        case QuickBarConnectEvent.ADD_CUSTOM_CATEGORY:
          await this.addCustomCategory(bundleName, data, reply);
          break;
        case QuickBarConnectEvent.UPDATE_CUSTOM_CATEGORY:
          await this.updateCustomCategory(bundleName, data, reply);
          break;
        case QuickBarConnectEvent.DELETE_CUSTOM_CATEGORY:
          await this.deleteCustomCategory(bundleName, data, reply);
          break;
        case QuickBarConnectEvent.GET_TASKS_FROM_CATEGORY:
          await this.getTasksFromCategory(bundleName, data, reply);
          break;
        case QuickBarConnectEvent.ADD_QUICK_TASK:
          await this.addQuickTask(bundleName, data, reply);
          break;
        case QuickBarConnectEvent.UPDATE_QUICK_TASK:
          await this.updateQuickTask(bundleName, data, reply);
          break;
        case QuickBarConnectEvent.DELETE_QUICK_TASK:
          await this.deleteQuickTask(bundleName, data, reply);
          break;
        case QuickBarConnectEvent.ADD_QUICK_BAR_GROUP:
          await this.addQuickBarGroup(bundleName, data, reply);
          break;
        case QuickBarConnectEvent.GET_QUICK_BAR_GROUPS:
          await this.getQuickBarGroups(bundleName, reply);
          break;
        case QuickBarConnectEvent.DELETE_QUICK_BAR_GROUP:
          await this.deleteQuickBarGroup(bundleName, data, reply);
          break;
        case QuickBarConnectEvent.SET_WINDOW_TO_GROUP:
          await this.setWindowToGroup(bundleName, data, reply);
          break;
        case QuickBarConnectEvent.SET_QUICK_BAR_COMBINE_ICON:
          await this.setQuickBarCombineIcon(bundleName, data, reply);
          break;
        case QuickBarConnectEvent.SET_QUICK_BAR_LAYERED_ICON:
          await this.setQuickBarLayeredIcon(bundleName, data, reply);
          break;
        case QuickBarConnectEvent.SET_PROGRESS_STATE:
          await this.setProgressState(bundleName, data, reply);
          break;
        case QuickBarConnectEvent.SET_PROGRESS_VALUE:
          await this.setProgressValue(bundleName, data, reply);
          break;
        case QuickBarConnectEvent.IS_QUICKBAR_CAPABILITY_SUPPORTED:
          // 手机形态已在方法入口返回 false，此处为非手机（PC/平板）形态，快捷栏能力可用。
          // 回包协议与 kit 侧 handleReplyMessage 对齐：先回 error 标志位(false)，再回能力值
          reply.writeBoolean(false);
          reply.writeBoolean(true);
          break;
      }
      return true;
    } catch (err) {
      log.showError(`onRemoteMessageRequest err code: ${err.code}`);
      return false;
    }
  }

  private async getCustomCategories(bundleName: string, reply: rpc.MessageSequence): Promise<void> {
    log.showInfo(`getCustomCategories`);
    const res = await QuickBarServiceManager.getInstance().getCustomCategories(bundleName, reply);
    this.processErrorCode(res, reply);
  }

  private async addCustomCategory(bundleName: string, data: rpc.MessageSequence,
    reply: rpc.MessageSequence): Promise<void> {
    log.showInfo(`addCustomCategory`);
    PcDockHiSysEventMgr.reportOperationCategory(bundleName, 'addMenu');
    const res: number = await QuickBarServiceManager.getInstance().addCustomCategory(bundleName, data, reply);
    this.processErrorCode(res, reply);
  }

  private async updateCustomCategory(bundleName: string, data: rpc.MessageSequence,
    reply: rpc.MessageSequence): Promise<void> {
    log.showInfo(`updateCustomCategory`);
    const res: number = await QuickBarServiceManager.getInstance().updateCustomCategory(bundleName, data, reply);
    this.processErrorCode(res, reply);
  }

  private async deleteCustomCategory(bundleName: string, data: rpc.MessageSequence,
    reply: rpc.MessageSequence): Promise<void> {
    log.showInfo(`deleteCustomCategory`);
    PcDockHiSysEventMgr.reportOperationCategory(bundleName, 'delMenu');
    const res: number = await QuickBarServiceManager.getInstance().deleteCustomCategory(bundleName, data, reply);
    this.processErrorCode(res, reply);
  }

  private async getTasksFromCategory(bundleName: string, data: rpc.MessageSequence,
    reply: rpc.MessageSequence): Promise<void> {
    log.showInfo(`getTasksFromCategory`);
    const res = await QuickBarServiceManager.getInstance().getTasksFromCategory(bundleName, data, reply);
    this.processErrorCode(res, reply);
  }

  private async addQuickTask(bundleName: string, data: rpc.MessageSequence, reply: rpc.MessageSequence): Promise<void> {
    log.showInfo(`addQuickTask`);
    PcDockHiSysEventMgr.reportOperationTask(bundleName, 'addMenu');
    const res = await QuickBarServiceManager.getInstance().addQuickTask(bundleName, data, reply);
    log.showInfo(`addQuickTask`);
    this.processErrorCode(res, reply);
  }

  private async updateQuickTask(bundleName: string, data: rpc.MessageSequence,
    reply: rpc.MessageSequence): Promise<void> {
    log.showInfo(`updateQuickTask`);
    const res: number = await QuickBarServiceManager.getInstance().updateQuickTask(bundleName, data, reply);
    this.processErrorCode(res, reply);
  }

  private async deleteQuickTask(bundleName: string, data: rpc.MessageSequence,
    reply: rpc.MessageSequence): Promise<void> {
    log.showInfo(`deleteQuickTask`);
    PcDockHiSysEventMgr.reportOperationTask(bundleName, 'delMenu');
    const res: number = await QuickBarServiceManager.getInstance().deleteQuickTask(bundleName, data, reply);
    this.processErrorCode(res, reply);
  }

  private async addQuickBarGroup(bundleName: string, data: rpc.MessageSequence,
    reply: rpc.MessageSequence): Promise<void> {
    log.showInfo(`addQuickBarGroup`);
    PcDockHiSysEventMgr.reportOperationCategory(bundleName, 'addMenu');
    const res: number = await QuickBarServiceManager.getInstance().addQuickBarGroup(bundleName, data, reply);
    this.processErrorCode(res, reply);
  }

  private async getQuickBarGroups(bundleName: string, reply: rpc.MessageSequence): Promise<void> {
    log.showInfo(`getQuickBarGroups`);
    const res: number = await QuickBarServiceManager.getInstance().getQuickBarGroups(bundleName, reply);
    this.processErrorCode(res, reply);
  }

  private async deleteQuickBarGroup(bundleName: string, data: rpc.MessageSequence,
    reply: rpc.MessageSequence): Promise<void> {
    log.showInfo(`deleteQuickBarGroup`);
    PcDockHiSysEventMgr.reportOperationCategory(bundleName, 'delMenu');
    const res: number = await QuickBarServiceManager.getInstance().deleteQuickBarGroup(bundleName, data, reply);
    this.processErrorCode(res, reply);
  }

  private async setWindowToGroup(bundleName: string, data: rpc.MessageSequence,
    reply: rpc.MessageSequence): Promise<void> {
    log.showInfo(`setWindowToGroup`);
    const res: number = await QuickBarServiceManager.getInstance().setWindowToGroup(bundleName, data, reply);
    this.processErrorCode(res, reply);
  }

  private async setQuickBarCombineIcon(bundleName: string, data: rpc.MessageSequence,
    reply: rpc.MessageSequence): Promise<void> {
    log.showInfo(`setQuickBarCombineIcon bundleName: ${bundleName}`);
    if (!this.checkCallingPermission()) {
      this.writeErrorCode(ErrorCode.NO_PERMISSION, reply);
      return;
    }
    const res: number = await QuickBarServiceManager.getInstance().setQuickBarCombineIcon(bundleName, data, reply);
    this.processErrorCode(res, reply);
  }

  private async setQuickBarLayeredIcon(bundleName: string, data: rpc.MessageSequence,
    reply: rpc.MessageSequence): Promise<void> {
    log.showInfo(`setQuickBarLayeredIcon bundleName: ${bundleName}`);
    if (!this.checkCallingPermission()) {
      this.writeErrorCode(ErrorCode.NO_PERMISSION, reply);
      return;
    }
    const res: number = await QuickBarServiceManager.getInstance().setQuickBarLayeredIcon(bundleName, data, reply);
    this.processErrorCode(res, reply);
  }

  private async setProgressState(bundleName: string, data: rpc.MessageSequence,
    reply: rpc.MessageSequence): Promise<void> {
    log.showInfo(`setProgressState bundleName: ${bundleName}`);
    if (!this.checkCallingPermission()) {
      this.writeErrorCode(ErrorCode.NO_PERMISSION, reply);
      return;
    }
    const res: number = await QuickBarServiceManager.getInstance().setProgressState(bundleName, data, reply);
    this.processErrorCode(res, reply);
  }

  private async setProgressValue(bundleName: string, data: rpc.MessageSequence,
    reply: rpc.MessageSequence): Promise<void> {
    log.showInfo(`setProgressValue bundleName: ${bundleName}`);
    if (!this.checkCallingPermission()) {
      this.writeErrorCode(ErrorCode.NO_PERMISSION, reply);
      return;
    }
    const res: number = await QuickBarServiceManager.getInstance().setProgressValue(bundleName, data, reply);
    this.processErrorCode(res, reply);
  }

  // 校验调用方是否具备 ohos.permission.SET_ABILITY_INSTANCE_INFO
  private checkCallingPermission(): boolean {
    try {
      const callerTokenId: number = rpc.IPCSkeleton.getCallingTokenId();
      const accessManager: abilityAccessCtrl.AtManager = abilityAccessCtrl.createAtManager();
      const grantStatus: abilityAccessCtrl.GrantStatus =
        accessManager.verifyAccessTokenSync(callerTokenId, PERMISSION_SET_ABILITY_INSTANCE_INFO);
      if (grantStatus === abilityAccessCtrl.GrantStatus.PERMISSION_DENIED) {
        log.showError(`checkCallingPermission denied, tokenId: ${callerTokenId}`);
        return false;
      }
      return true;
    } catch (err) {
      log.showError(`checkCallingPermission failed, code: ${err?.code}, msg: ${err?.message}`);
      return false;
    }
  }

  private writeErrorCode(errorCode: number, reply: rpc.MessageSequence): void {
    reply.writeBoolean(true);
    reply.writeInt(errorCode);
  }

  private processErrorCode(res: number, reply: rpc.MessageSequence): void {
    if (res !== ErrorCode.OK) {
      reply.writeBoolean(res !== ErrorCode.OK);
      reply.writeInt(res);
    }
  }
}

export function createQuickBarStub(des: string): QuickBarStub {
  return new QuickBarStub(des);
}