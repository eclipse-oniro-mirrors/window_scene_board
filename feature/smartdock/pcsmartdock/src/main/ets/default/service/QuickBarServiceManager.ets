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

import image from '@ohos.multimedia.image';
import { CheckEmptyUtils, LogDomain, Logger } from '@ohos/basicutils';
import { DockMenuTaskManager } from '../manager/DockMenuTaskManager';
import { rpc } from '@kit.IPCKit';
import { DockMenuTaskInfo } from '../bean/DockMenuTaskInfo';
import { DockMenuTaskUtils, ErrorCode } from '../utils/DockMenuTaskUtils';
import { SCBSceneSessionManager } from '@ohos/windowscene';
import {
  DockMenuCategory,
  ParameterItem,
  QuickTask,
  QuickTaskInfo
} from '../model/DockMenuCategory';
import { DockIconOverrideManager, DockProgressState } from '../model/DockIconOverrideModel';

export enum QuickBarConnectEvent {
  UNKNOWN = -1,
  GET_CUSTOM_CATEGORIES = 1,
  ADD_CUSTOM_CATEGORY = 2,
  UPDATE_CUSTOM_CATEGORY = 3,
  DELETE_CUSTOM_CATEGORY = 4,
  GET_TASKS_FROM_CATEGORY = 5,
  ADD_QUICK_TASK = 6,
  UPDATE_QUICK_TASK = 7,
  DELETE_QUICK_TASK = 8,
  // Desktop Extension Kit 分组接口命令码，需与 kit 侧保持一致
  ADD_QUICK_BAR_GROUP = 9,
  GET_QUICK_BAR_GROUPS = 10,
  DELETE_QUICK_BAR_GROUP = 11,
  SET_WINDOW_TO_GROUP = 12,
  // 快捷栏图标与进度接口命令码，需与 kit 侧保持一致
  SET_QUICK_BAR_COMBINE_ICON = 13,
  SET_QUICK_BAR_LAYERED_ICON = 14,
  SET_PROGRESS_STATE = 15,
  SET_PROGRESS_VALUE = 16,
  // 能力查询命令码，需与 kit 侧 IS_QUICKBAR_CAPABILITY_SUPPORTED 保持一致
  IS_QUICKBAR_CAPABILITY_SUPPORTED = 17
}

const TAG = 'QuickBarServiceManager';
const log: Logger = Logger.getLogHelper(LogDomain.HOME);

export class QuickBarServiceManager {
  private static instance: QuickBarServiceManager | undefined = undefined;
  private taskManager: DockMenuTaskManager = DockMenuTaskManager.getInstance();

  public static getInstance(): QuickBarServiceManager {
    if (!QuickBarServiceManager.instance) {
      QuickBarServiceManager.instance = new QuickBarServiceManager();
    }
    return QuickBarServiceManager.instance;
  }

  private constructor() {
  }

  private getOptions(data: rpc.MessageSequence): QuickTaskInfo {
    let taskInfo: QuickTaskInfo = new QuickTaskInfo(data.readString(), data.readString(),
      data.readBoolean() ? data.readString() : undefined,
      data.readBoolean() ? image.createPixelMapFromParcel(data) : undefined,
      data.readBoolean() ? data.readString() : undefined,
      data.readBoolean() ? JSON.parse(data.readString()) as ParameterItem[] : undefined);
    return taskInfo;
  }

  public async getCustomCategories(bundleName: string, reply: rpc.MessageSequence): Promise<number> {
    let categoryList = await this.taskManager.getCategoryList(bundleName);
    if (!CheckEmptyUtils.isEmptyArr(categoryList)) {
      reply.writeBoolean(false);
      reply.writeInt(categoryList?.length);
      log.showWarn(TAG, 'getCustomCategories_length_'+categoryList.length);
      reply.writeParcelableArray(DockMenuTaskUtils.getParcelCategoryList(categoryList));
      return ErrorCode.OK;
    } else {
      return ErrorCode.CATEGORY_NOT_FOUND;
    }
  }

  public async addCustomCategory(bundleName: string,
    data: rpc.MessageSequence, reply: rpc.MessageSequence): Promise<number> {
    let category = new DockMenuCategory();
    category.bundleName = bundleName;
    category.categoryName = data.readString();

    let res = await this.taskManager.addCategory(category);
    if (typeof res === 'number') {
      return res;
    }

    let out = DockMenuTaskUtils.getParcelCategory(res);
    log.showWarn(TAG, 'DockMenuCategory:' + JSON.stringify(res));
    reply.writeBoolean(false);
    reply.writeParcelable(out);
    return ErrorCode.OK;
  }

  public async updateCustomCategory(bundleName: string,
    data: rpc.MessageSequence, reply: rpc.MessageSequence): Promise<number> {
    let category = new DockMenuCategory();
    category.bundleName = bundleName;
    category.categoryId = data.readInt();
    category.categoryName = data.readString();
    return await this.taskManager.updateCategory(category);
  }

  public async deleteCustomCategory(bundleName: string,
    data: rpc.MessageSequence, reply: rpc.MessageSequence): Promise<number> {
    let categoryId = data.readInt();
    return await this.taskManager.deleteCategory(bundleName, categoryId);
  }

  public async getTasksFromCategory(bundleName: string,
    data: rpc.MessageSequence, reply: rpc.MessageSequence): Promise<number> {
    let categoryId = data.readInt();
    let res = await this.taskManager.getTaskList(bundleName, categoryId);
    if (typeof res === 'number' ) {
      return res;
    }
    let taskList = DockMenuTaskUtils.getParcelTaskList(res);
    reply.writeBoolean(false);
    reply.writeInt(taskList.length);
    reply.writeParcelableArray(taskList);
    return ErrorCode.OK;
  }

  public async addQuickTask(bundleName: string, data: rpc.MessageSequence,
    reply: rpc.MessageSequence): Promise<number> {
    let input = new QuickTask(0, data.readInt(), this.getOptions(data));
    let task: DockMenuTaskInfo = await DockMenuTaskUtils.getMenuTask(bundleName, input);
    let res = await this.taskManager.addTask(task);
    if (typeof res === 'number') {
      return res;
    }
    reply.writeBoolean(false);
    reply.writeParcelable(DockMenuTaskUtils.getParcelTask(res));
    log.showWarn(TAG, 'addQuickTaskFirst_'+JSON.stringify(res));
    return ErrorCode.OK;
  }

  public async updateQuickTask(bundleName: string,
    data: rpc.MessageSequence, reply: rpc.MessageSequence): Promise<number> {
    let quickTask = new QuickTask(data.readInt(), data.readInt(), this.getOptions(data));
    log.showWarn(TAG, 'updateQuickTask_'+JSON.stringify(quickTask));
    let menuTask: DockMenuTaskInfo = await DockMenuTaskUtils.getMenuTask(bundleName, quickTask);
    let res = await this.taskManager.updateTask(menuTask);
    log.showWarn(TAG, `updateQuickTask res:${res}`);
    return res;
  }

  public async deleteQuickTask(bundleName: string,
    data: rpc.MessageSequence, reply: rpc.MessageSequence): Promise<number> {
    const deleteTaskId = data.readInt();
    return await this.taskManager.deleteTask(bundleName, deleteTaskId);
  }

  /**
   * 新增快捷栏分组（addQuickBarGroup，命令码 9）。
   * 服务端权威去重：同一 bundleName 下 groupKey 已存在时返回 GROUP_ALREADY_EXISTS(1020210005)。
   */
  public async addQuickBarGroup(bundleName: string,
    data: rpc.MessageSequence, reply: rpc.MessageSequence): Promise<number> {
    let groupKey: string = data.readString();
    let groupIcon = image.createPixelMapFromParcel(data);
    let category = new DockMenuCategory();
    category.bundleName = bundleName;
    category.categoryName = groupKey;
    category.categoryIconImg = groupIcon;

    let res = await this.taskManager.addCategory(category);
    if (res === ErrorCode.CATEGORY_NAME_DUPLICATE) {
      log.showError(TAG, `addQuickBarGroup failed, group already exists:${groupKey}`);
      return ErrorCode.GROUP_ALREADY_EXISTS;
    }
    if (typeof res === 'number') {
      return res;
    }
    log.showInfo(TAG, `addQuickBarGroup success, categoryId:${res.categoryId}`);
    reply.writeBoolean(false);
    return ErrorCode.OK;
  }

  /**
   * 查询该应用的全部快捷栏分组（getQuickBarGroups，命令码 10）。
   * 无分组时按接口声明返回 GROUP_NOT_FOUND(1020210006)。
   */
  public async getQuickBarGroups(bundleName: string, reply: rpc.MessageSequence): Promise<number> {
    let categoryList = await this.taskManager.getCategoryList(bundleName);
    if (CheckEmptyUtils.isEmptyArr(categoryList)) {
      log.showWarn(TAG, `getQuickBarGroups no group, bundleName:${bundleName}`);
      return ErrorCode.GROUP_NOT_FOUND;
    }
    reply.writeBoolean(false);
    reply.writeInt(categoryList.length);
    categoryList.forEach((category: DockMenuCategory) => {
      reply.writeString(category.categoryName);
      if (category.categoryIconImg) {
        reply.writeBoolean(true);
        category.categoryIconImg.marshalling(reply);
      } else {
        reply.writeBoolean(false);
      }
    });
    return ErrorCode.OK;
  }

  /**
   * 删除指定 groupKey 的分组（deleteQuickBarGroup，命令码 11）；分组不存在返回 GROUP_NOT_FOUND。
   */
  public async deleteQuickBarGroup(bundleName: string,
    data: rpc.MessageSequence, reply: rpc.MessageSequence): Promise<number> {
    let groupKey: string = data.readString();
    let category = await this.getCategoryByKey(bundleName, groupKey);
    if (!category) {
      log.showError(TAG, `deleteQuickBarGroup failed, group not found:${groupKey}`);
      return ErrorCode.GROUP_NOT_FOUND;
    }
    // deleteCategory 只会返回 OK / CATEGORY_NOT_FOUND，这里统一映射成分组接口的 GROUP_NOT_FOUND
    let res = await this.taskManager.deleteCategory(bundleName, category.categoryId);
    if (res !== ErrorCode.OK) {
      return ErrorCode.GROUP_NOT_FOUND;
    }
    reply.writeBoolean(false);
    return ErrorCode.OK;
  }

  /**
   * 设置窗口所属分组（setWindowToGroup，命令码 12）。不传 groupKey 表示把窗口从分组移除。
   * 窗口不存在返回 WINDOW_NOT_FOUND(1020210007)，分组不存在返回 GROUP_NOT_FOUND(1020210006)。
   */
  public async setWindowToGroup(bundleName: string,
    data: rpc.MessageSequence, reply: rpc.MessageSequence): Promise<number> {
    let windowId: number = data.readInt();
    let hasGroupKey: boolean = data.readBoolean();
    let groupKey: string = hasGroupKey ? data.readString() : '';
    if (!this.isWindowExist(windowId)) {
      log.showError(TAG, `setWindowToGroup failed, window not found:${windowId}`);
      return ErrorCode.WINDOW_NOT_FOUND;
    }
    if (!hasGroupKey) {
      let removeRes = await this.taskManager.removeWindowGroup(bundleName, windowId);
      if (removeRes !== ErrorCode.OK) {
        return removeRes;
      }
      reply.writeBoolean(false);
      return ErrorCode.OK;
    }
    let category = await this.getCategoryByKey(bundleName, groupKey);
    if (!category) {
      log.showError(TAG, `setWindowToGroup failed, group not found:${groupKey}`);
      return ErrorCode.GROUP_NOT_FOUND;
    }
    let res = await this.taskManager.addWindowGroup(bundleName, category.categoryId, windowId);
    if (res !== ErrorCode.OK) {
      return res;
    }
    reply.writeBoolean(false);
    return ErrorCode.OK;
  }

  /**
   * 设置快捷栏融合图标（setQuickBarCombineIcon，命令码 13）。
   * 图标按调用方 bundleName 覆盖到快捷栏应用图标上。
   */
  public async setQuickBarCombineIcon(bundleName: string,
    data: rpc.MessageSequence, reply: rpc.MessageSequence): Promise<number> {
    let combineIcon: image.PixelMap | undefined = this.readPixelMap(data);
    if (!combineIcon) {
      log.showError(TAG, `setQuickBarCombineIcon invalid icon, bundleName:${bundleName}`);
      return ErrorCode.ICON_NOT_FOUND;
    }
    DockIconOverrideManager.getInstance().setCombineIcon(bundleName, combineIcon);
    reply.writeBoolean(false);
    return ErrorCode.OK;
  }

  /**
   * 设置快捷栏分层图标（setQuickBarLayeredIcon，命令码 14）。
   * 入参顺序需与 kit 侧保持一致：foregroundIcon、backgroundIcon。
   */
  public async setQuickBarLayeredIcon(bundleName: string,
    data: rpc.MessageSequence, reply: rpc.MessageSequence): Promise<number> {
    let foregroundIcon: image.PixelMap | undefined = this.readPixelMap(data);
    let backgroundIcon: image.PixelMap | undefined = this.readPixelMap(data);
    if (!foregroundIcon || !backgroundIcon) {
      log.showError(TAG, `setQuickBarLayeredIcon invalid icon, bundleName:${bundleName}`);
      return ErrorCode.ICON_NOT_FOUND;
    }
    DockIconOverrideManager.getInstance().setLayeredIcon(bundleName, foregroundIcon, backgroundIcon);
    reply.writeBoolean(false);
    return ErrorCode.OK;
  }

  /**
   * 设置快捷栏图标进度状态（setProgressState，命令码 15）。
   */
  public async setProgressState(bundleName: string,
    data: rpc.MessageSequence, reply: rpc.MessageSequence): Promise<number> {
    let state: number = data.readInt();
    if (state < DockProgressState.NO_PROGRESS || state > DockProgressState.ERROR) {
      log.showError(TAG, `setProgressState invalid state:${state}, bundleName:${bundleName}`);
      return ErrorCode.INVALID_PARAMETER;
    }
    DockIconOverrideManager.getInstance().setProgressState(bundleName, state);
    reply.writeBoolean(false);
    return ErrorCode.OK;
  }

  /**
   * 设置快捷栏图标进度值（setProgressValue，命令码 16）。
   * 取值范围：completed∈[0,100]，total∈(0,100]，且 completed <= total。
   */
  public async setProgressValue(bundleName: string,
    data: rpc.MessageSequence, reply: rpc.MessageSequence): Promise<number> {
    let completed: number = data.readInt();
    let total: number = data.readInt();
    if (completed < 0 || completed > 100 || total <= 0 || total > 100 || completed > total) {
      log.showError(TAG, `setProgressValue invalid value:${completed}/${total}, bundleName:${bundleName}`);
      return ErrorCode.INVALID_PARAMETER;
    }
    DockIconOverrideManager.getInstance().setProgressValue(bundleName, completed, total);
    reply.writeBoolean(false);
    return ErrorCode.OK;
  }

  /**
   * 从 MessageSequence 中读取 PixelMap，读取失败返回 undefined
   */
  private readPixelMap(data: rpc.MessageSequence): image.PixelMap | undefined {
    try {
      let pixelMap: image.PixelMap = image.createPixelMapFromParcel(data);
      return CheckEmptyUtils.isEmptyPixelMap(pixelMap) ? undefined : pixelMap;
    } catch (err) {
      log.showError(TAG, `readPixelMap failed, code: ${err?.code}, msg: ${err?.message}`);
      return undefined;
    }
  }

  /**
   * 按 groupKey 精确查找分组，未找到返回 undefined
   */
  private async getCategoryByKey(bundleName: string, groupKey: string): Promise<DockMenuCategory | undefined> {
    let categoryList = await this.taskManager.getCategoryList(bundleName);
    if (CheckEmptyUtils.isEmptyArr(categoryList)) {
      return undefined;
    }
    return categoryList.find((item: DockMenuCategory) => item.categoryName === groupKey);
  }

  /**
   * 校验窗口是否存在。本版本 Session::GetWindowId() 直接返回 persistentId，故按 persistentId 匹配。
   */
  private isWindowExist(windowId: number): boolean {
    const manager = SCBSceneSessionManager.getInstance();
    if (manager.getContainerSessionList().findByPersistentId(windowId)) {
      return true;
    }
    if (manager.getFloatingSessionList().findByPersistentId(windowId)) {
      return true;
    }
    if (manager.getSpecialContainerSessionList().findByPersistentId(windowId)) {
      return true;
    }
    return false;
  }
}