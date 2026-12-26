#!/usr/bin/env python3
# -*- coding: utf-8 -*-
# Copyright (c) 2023-2026 Huawei Device Co., Ltd.
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
"""按 SceneBoard 工程配置拉取预编译 SDK 包到私有目录。

流程（复用 build/scripts/download_sdk.py，不在本脚本重复实现下载逻辑）：
  1) 从 SceneBoard 的 build-profile.json5 读取 compileSdkVersion（如 26.1.0）；
  2) 若 prebuilts/ohos-sdk/linux-sceneboard/<version> 已存在则直接跳过；
  3) 在临时目录里伪造一个最小根目录（只有 build/config/BUILDCONFIG.gn），
     以它为 cwd 调用 build/scripts/download_sdk.py，让现有脚本把包下载解压到
     临时目录的 prebuilts/ohos-sdk/linux/<version>，不碰共享的 prebuilts/ohos-sdk；
  4) 校验解出的 SDK 版本与工程配置一致后，移动到
     prebuilts/ohos-sdk/linux-sceneboard/<version>/，删除临时目录；
  5) 写出 GN action 的 stamp / depfile（依赖 build-profile.json5 和 download_sdk.py）。

注意：不做 update-sdk-interface.js 打桩（SceneBoard 的接口打桩由 hvigorfile.ts
中的 updateSdkInterface 钩子调用 hvigor/update-sdk-interface.js 完成）。

手动执行：
  python3 foundation/window/scene_board/scripts/sync_sdk.py
  python3 foundation/window/scene_board/scripts/sync_sdk.py --force
"""

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

SCRIPT_DIR = Path(__file__).resolve().parent
PROJECT_DIR = SCRIPT_DIR.parent              # foundation/window/scene_board
REPO_ROOT = PROJECT_DIR.parents[2]           # OpenHarmony 源码根目录
PROFILE_PATH = PROJECT_DIR / "build-profile.json5"
DEFAULT_TARGET_HOME = REPO_ROOT / "prebuilts" / "ohos-sdk" / "linux-sceneboard"
DOWNLOAD_SDK_PY = REPO_ROOT / "build" / "scripts" / "download_sdk.py"
UPDATE_SDK_JS = PROJECT_DIR / "hvigor" / "update-sdk-interface.js"


def log(msg):
    print("[SceneBoard SDK] {}".format(msg), flush=True)


def read_project_sdk_version(profile_path=PROFILE_PATH):
    text = Path(profile_path).read_text(encoding="utf-8", errors="ignore")
    products_block = text
    match = re.search(
        r'"products"\s*:\s*\[(.*?)\]\s*,\s*"signingConfigs"', text, re.S)
    if match:
        products_block = match.group(1)
    versions = {}
    for item in re.finditer(
            r'"name"\s*:\s*"([^"]+)"[^{}]*?'
            r'"compileSdkVersion"\s*:\s*"?([^",}\s]+)"?',
            products_block, re.S):
        versions[item.group(1)] = item.group(2).strip()
    if not versions:
        fallback = re.search(
            r'"compileSdkVersion"\s*:\s*"?([^",}\s]+)"?', text)
        if not fallback:
            raise RuntimeError("无法从 {} 读取 compileSdkVersion".format(profile_path))
        return fallback.group(1).strip()
    version = versions.get("default") or next(iter(versions.values()))
    distinct = sorted(set(versions.values()))
    if len(distinct) > 1:
        log("警告: build-profile.json5 多个 product 的 compileSdkVersion 不一致: {}，"
            "使用 default 对应的 {}".format(versions, version))
    return version


def default_source_for(api_version):
    """按 SDK 版本给出 download_sdk.py 的日构建分支/组件名，可用参数覆盖。"""
    if api_version.startswith("26.1"):
        return "master", "ohos-sdk-full"
    if api_version.startswith("26.0"):
        return "OpenHarmony-7.0-Release", "ohos-sdk-full_7.0-Release"
    if api_version == "23":
        return "OpenHarmony-6.1-LTS", "ohos-sdk-full_6.1-LTS"
    return "master", "ohos-sdk-full"


def verify_sdk_version(sdk_dir, expected_version):
    pkg = sdk_dir / "ets" / "oh-uni-package.json"
    if not pkg.is_file():
        raise RuntimeError("下载的 SDK 缺少 ets/oh-uni-package.json: {}".format(sdk_dir))
    try:
        info = json.loads(pkg.read_text(encoding="utf-8"))
    except Exception:
        return
    platform = str(info.get("platformVersion") or "")
    api = str(info.get("apiVersion") or "")
    log("SDK 包信息: version={} apiVersion={} platformVersion={}".format(
        info.get("version"), api, platform))
    # 新版点分 SDK 版本（如 26.1.0）要求与工程配置一致；旧整数 API 版本沿用原校验
    if "." in expected_version and platform and \
            platform != expected_version and api != expected_version:
        raise RuntimeError(
            "download_sdk.py 下载的 SDK 版本为 platformVersion={} / apiVersion={}，"
            "与工程配置 compileSdkVersion={} 不一致；请检查 --branch/--product-name "
            "或删除临时结果后重试".format(platform, api, expected_version))


def find_node():
    node_base = REPO_ROOT / "prebuilts" / "build-tools" / "common" / "nodejs"
    candidates = sorted(node_base.glob("node-v*/bin/node"), reverse=True)
    candidates.append(node_base / "current" / "bin" / "node")
    for path in candidates:
        if path.is_file():
            return path
    raise RuntimeError("找不到 prebuilts 下的 node")


def apply_sdk_stub(sdk_dir):
    """在 compile_app 计算 SDK 指纹之前执行 update-sdk-interface.js 打桩。"""
    node = find_node()
    log("执行接口打桩: {} {} {}".format(node, UPDATE_SDK_JS, sdk_dir))
    proc = subprocess.run(
        [str(node), str(UPDATE_SDK_JS), str(sdk_dir)],
        cwd=str(PROJECT_DIR), capture_output=True, text=True)
    output = (proc.stdout + "\n" + proc.stderr).strip()
    for line in output.splitlines():
        if line.strip():
            log("  [stub] {}".format(line.strip()))
    if proc.returncode != 0 or "fail" in output.lower():
        raise RuntimeError("update-sdk-interface.js 执行失败")


def active_stub_sources():
    files = set()
    if UPDATE_SDK_JS.is_file():
        for line in UPDATE_SDK_JS.read_text(encoding="utf-8", errors="ignore").splitlines():
            if line.lstrip().startswith("//"):
                continue
            match = re.search(r"file:\s*'([^']+)'", line)
            if match:
                src = (PROJECT_DIR / "hvigor" / match.group(1)).resolve()
                if src.is_file():
                    files.add(src)
    return files


def fetch_sdk(sdk_version, target_home, args):
    target_dir = target_home / sdk_version
    if (target_dir / "ets" / "oh-uni-package.json").is_file() and not args.force:
        log("SceneBoard 私有 SDK 已存在，跳过下载: {}".format(target_dir))
        if not args.dry_run:
            apply_sdk_stub(target_dir)
        return target_dir

    branch, product = args.branch, args.product_name
    if not branch or not product:
        default_branch, default_product = default_source_for(sdk_version)
        branch = branch or default_branch
        product = product or default_product
    log("使用 build/scripts/download_sdk.py 拉取 SDK: version={} branch={} product={}".format(
        sdk_version, branch, product))
    if args.dry_run:
        return None

    target_home.mkdir(parents=True, exist_ok=True)
    temp_root = target_home / ".fetch-tmp-{}".format(os.getpid())
    if temp_root.exists():
        shutil.rmtree(temp_root)
    try:
        # download_sdk.py 通过向上查找 build/config/BUILDCONFIG.gn 确定根目录；
        # 构造最小临时根，让它把产物落在 temp_root/prebuilts 下。
        (temp_root / "build" / "config").mkdir(parents=True)
        (temp_root / "build" / "config" / "BUILDCONFIG.gn").write_text("")
        cmd = [
            sys.executable, str(DOWNLOAD_SDK_PY),
            "--branch", branch,
            "--product-name", product,
            "--api-version", sdk_version,
        ]
        log("执行: {} (cwd={})".format(" ".join(cmd), temp_root))
        proc = subprocess.run(cmd, cwd=str(temp_root))
        if proc.returncode != 0:
            raise RuntimeError("download_sdk.py 执行失败 (rc={})".format(proc.returncode))

        fetched_dir = temp_root / "prebuilts" / "ohos-sdk" / "linux" / sdk_version
        if not fetched_dir.is_dir():
            raise RuntimeError(
                "download_sdk.py 未生成产物 {}（可能该分支没有匹配组件 {} 的构建，"
                "可用 --branch/--product-name 指定）".format(fetched_dir, product))
        verify_sdk_version(fetched_dir, sdk_version)

        if target_dir.exists():
            shutil.rmtree(target_dir)
        target_dir.parent.mkdir(parents=True, exist_ok=True)
        shutil.move(str(fetched_dir), str(target_dir))
        log("SDK 已准备完成: {}".format(target_dir))
        apply_sdk_stub(target_dir)
        return target_dir
    finally:
        shutil.rmtree(temp_root, ignore_errors=True)


def write_depfile(depfile_path, stamp_target, deps):
    cwd = Path.cwd()

    def rel(path):
        try:
            return os.path.relpath(str(path), str(cwd)).replace("\\", "/")
        except ValueError:
            return str(path)

    def esc(text):
        return text.replace("$", "$$").replace(" ", "\\ ")

    Path(depfile_path).parent.mkdir(parents=True, exist_ok=True)
    Path(depfile_path).write_text(
        "{}: {}\n".format(esc(stamp_target),
                          " ".join(esc(rel(p)) for p in deps)),
        encoding="utf-8")


def touch(path):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("", encoding="utf-8")


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sdk-version", default=None,
                        help="覆盖 build-profile.json5 中的 compileSdkVersion")
    parser.add_argument("--profile", default=str(PROFILE_PATH),
                        help="SceneBoard build-profile.json5 路径")
    parser.add_argument("--target-home", default=str(DEFAULT_TARGET_HOME),
                        help="私有 SDK 根目录（默认 prebuilts/ohos-sdk/linux-sceneboard）")
    parser.add_argument("--branch", default=None,
                        help="传给 download_sdk.py 的 --branch（默认按 SDK 版本推断）")
    parser.add_argument("--product-name", default=None,
                        help="传给 download_sdk.py 的 --product-name（默认按 SDK 版本推断）")
    parser.add_argument("--force", action="store_true",
                        help="目标目录已存在时强制重新下载")
    parser.add_argument("--dry-run", action="store_true",
                        help="只打印将要执行的下载参数，不下载")
    parser.add_argument("--stamp", default=None, help="GN action stamp 输出路径")
    parser.add_argument("--depfile", default=None, help="GN action depfile 输出路径")
    args = parser.parse_args(argv)

    sdk_version = args.sdk_version or read_project_sdk_version(args.profile)
    log("SceneBoard 工程配置 compileSdkVersion = {}".format(sdk_version))
    fetch_sdk(sdk_version, Path(args.target_home).resolve(), args)

    if args.depfile:
        stamp_target = args.stamp or "SceneBoard_sync_sdk.stamp"
        deps = {Path(__file__).resolve(),
                Path(args.profile).resolve(),
                DOWNLOAD_SDK_PY.resolve(),
                UPDATE_SDK_JS.resolve()}
        deps.update(active_stub_sources())
        write_depfile(Path(args.depfile), stamp_target,
                      sorted(p for p in deps if p.is_file()))
    if args.stamp:
        touch(args.stamp)
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception as exc:
        log("错误: {}".format(exc))
        sys.exit(1)
