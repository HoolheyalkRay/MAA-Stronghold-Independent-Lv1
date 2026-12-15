# MAA 卫戍协议·独立模拟（规程等级1）全策略刷角标优化版

<table>
<tr>
<td valign="top">

> 因为 MAA 自带的刷角标小工具只能极速模式刷限定的策略，所以拿 Gemini 优化了去**独立模拟 · 规程等级 1** 刷所有策略。
> 本插件基于官方 **[MAA (MaaAssistantArknights)](https://github.com/MaaAssistantArknights/MaaAssistantArknights)** 制作——如果你还没有安装 MAA 本体，或想了解模拟器连接、基础配置等说明，请先前往 **[MAA 官方仓库](https://github.com/MaaAssistantArknights/MaaAssistantArknights)** / **[MAA 官网](https://maa.plus/)**。

### 核心优化亮点

- **全策略刷取模式**：相较原版仅支持「极速模拟（限定策略）」，新增 **「独立模拟 · 规程等级 1」**，覆盖全部 **61 个策略角标**（44 泛用 + 17 盟约，含禁用盟约自动切核心盟约）
- **100% 精准识别**：告别截图抠商店小图标的漏识/误判，内置 **PRTS《卫戍协议·规程》全 144 名干员静态表**（`operators.json`），直接查表精准识别阶级与盟约
- **定向羁绊构筑**：**优先三精准**（精准 > 奥术 > 迅捷），成型后卖卡/换人死保不拆；**只抓聚合奶**；魔王 / Mon3tr / 夏栎进黑名单
- **独立模拟经济逻辑**：适配 13 回合 + BOSS 经济，优先升 6 本、差 1~2 费智能卖弱卡升本、未满人口自动用余钱上满、满本主抓 7 大核心主力
- **站位与动态调位**：**右上红门前整列设为近战专属列**（远程禁入），满人口自动卖弱卡腾格保前排；每回合开战前自动**前移后排近战堵门 + 远程往前补位**；第 14 回合 BOSS 自动前移集火
- **局内弹窗全兼容**：完整兼容二选一 / 三选一（战术决策、道具/装备补给、追随者们「更换指令」等独立模拟特有弹窗）
- **即插即用 · 零残留卸载**：**~5 MB 即插即用补丁**，不动你的原版 `config/`，**点一下卸载 100% 还原官方原版、零残留**

</td>
<td width="340" align="center" valign="top">
<p align="center">
  <a href="./assets/all-strategies-clear.png">
    <img src="./assets/all-strategies-clear.png" width="320" alt="全 61 个策略通关角标实测长图" />
  </a>
  <br/>
  <sub><b>全 61 策略规程 1 通关角标实测</b><br/>44 泛用 + 17 盟约 · 点击图片放大查看原图</sub>
</p>
</td>
</tr>
</table>

---

## 前置环境准备（推荐 MuMu 12 模拟器 + 分辨率与 MAA 连接设置）

为了保证卫戍协议里的卡牌 OCR、备战席拖拽和站位坐标 100% 精准，**强烈推荐使用以下经过长期挂机验证的基准环境参数**：

### 1. 模拟器设置（推荐 MuMu 模拟器 12）
| 设置项 | 推荐参数 | 说明 |
| --- | --- | --- |
| 模拟器 | **MuMu 模拟器 12** | 实测截图稳定（单帧约 35ms），拖拽不丢帧 |
| 分辨率比例 | **严格 16:9**（推荐 `1280×720` / `1920×1080` / `3840×2160`） | 切勿使用异形屏、超宽屏或带黑边比例，否则地图格位与商店坐标会偏移 |
| 帧率 | **60 FPS** | 保证备战席与商店动画切换稳定被识别 |
| 游戏内设置 | 进入卫戍协议活动主界面即可直接启动 | 独立模拟规程 1 单局平均用时约 **15.5 分钟**（约 14~17 分钟）；最近 **54 局**连续挂机实测通关 **53 局**，通过率 **98.15%**（`53 / 54`） |

### 2. MAA 连接设置（设置 → 连接设置）
| 设置项 | 推荐参数 |
| --- | --- |
| 连接配置 | **`MuMuEmulator12`**（MuMu 模拟器 12） |
| ADB 路径 | 指向 MuMu 12 安装目录下的 `MuMu Player 12\nx_main\adb.exe` |
| 连接地址 | **`127.0.0.1:16384`**（多开请填写对应实例端口） |
| MuMu 12 专属增强 | **开启**（勾选 MuMu 12 增强模式，**关闭**桥接连接 `EnableBridgeConnection`） |
| 触控模式 | **`MiniTouch`** |
| ADB Lite | **关闭**（`EnableAdbLite: false`） |

> **多 MAA 防冲突提示**：如果你本机还有原版 MAA 设置了定时日常任务，挂卫戍协议时建议按「单局约 15~17 分钟」估算好局数上限，并勾选「完成后退出 MAA」，避免两个 MAA 争抢同一个 ADB 端口。

---

## 即插即用（3 步安装 · 1 步卸载）

### 安装步骤
> 适配基于 `.NET 10`（`dev-v2` 架构）的最新版官方 MAA。

1. 点击右侧 **[Releases](https://github.com/HoolheyalkRay/MAA-Stronghold-Independent-Lv1/releases)**，下载最新的 **`MAA-Stronghold-Lv1-Patch-v*.zip`**（约 5 MB）并完整解压。
2. 先**完全关闭正在运行的 MAA**，双击补丁里的 **`一键安装补丁.bat`**，在弹出的窗口里选中你的 MAA 根目录（包含 `MAA.exe` 的那个文件夹）。
3. 打开 MAA → 左侧 **小工具** → **卫戍协议** → 选择 **「独立模拟 · 规程等级 1」** 即可全自动开刷！

> **小提示**：刷角标期间建议在 MAA 设置里暂时关闭「自动更新」，防止重启后被官方版本自动覆盖回去。

### 一键卸载（点一下就弄干净）
刷完角标不想用了？**先关闭 MAA**，双击下面任意一个脚本即可 **100% 字节级还原回你的官方原版 MAA（不留任何多余文件）**：
- 直接双击你的 MAA 目录里的 **`一键卸载卫戍补丁.bat`**（还原完后连脚本和备份目录都会自动清理干净）；
- 或双击补丁包里的 **`一键卸载还原.bat`** 并选择你的 MAA 目录。

---

## 仓库目录说明

- [`configs/`](./configs)：可直接浏览和自定义的所有策略配置文件
  - `regulation/purchase.json`：7 大优先核心（塔露拉 → 赤刃明霄陈 → 维什戴尔 → 斩业星熊 → 逻各斯 → 蕾缪安 → 圣聆初雪）、5 阶主力白名单与黑名单
  - `regulation/economy.json`：独立模拟刷新与卖卡升本策略参数
  - `regulation/tiles.json`：#01 地图站位表（`path` 为右上红门近战专属列）
  - `regulation/operators.json`：PRTS《卫戍协议·规程》全 144 名干员阶级与盟约静态表
  - `tasks/StrongholdProtocol.json`：独立模拟入口与弹窗识别任务配置
- [`tools/`](./tools)：即插即用安装器、一键卸载还原脚本与补丁打包脚本
- [`source/stronghold-independent-lv1.patch`](./source/stronghold-independent-lv1.patch)：全部 C++ / C# / 资源改动的完整源码补丁（方便逐行审计）

---

## 常见问题与反馈

- **分辨率要求**：与官方 MAA 一致，推荐使用 **1280×720（16:9）**。
- **会不会改内存 / 封号？**：不会。与官方 MAA 一样，纯截图识别（OCR/模板匹配）+ 模拟触控操作。
- **卡在某个新策略弹窗怎么办？**：请直接到**本仓库的 [Issues 页面](https://github.com/HoolheyalkRay/MAA-Stronghold-Independent-Lv1/issues)** 反馈（请勿去 MAA 官方仓库反馈本插件问题，我在那边看不到），发帖时把 MAA 目录 `debug\stronghold\` 里的最新截图和 `debug\asst.log` 一并贴上来，很快就能补适配。
- **有优化建议怎么办？**：无论是运营逻辑、站位思路、干员黑名单/优先级还是新功能想法，都欢迎直接到**本仓库的 [Issues 页面](https://github.com/HoolheyalkRay/MAA-Stronghold-Independent-Lv1/issues)** 留言反馈！

---

## 开源协议与源码说明

- 本插件基于 [MaaAssistantArknights](https://github.com/MaaAssistantArknights/MaaAssistantArknights)（基准提交 `41c8724`）二次开发，遵循原项目 **AGPL-3.0** 开源协议（详见 [`LICENSE`](./LICENSE)）。
- 本次对官方 MAA 的全部 C++ / C# / JSON 源码改动均完整公开在 [`source/stronghold-independent-lv1.patch`](./source/stronghold-independent-lv1.patch)，可基于官方 `dev-v2` 直接 `git apply` 复现编译。
- 干员阶级与盟约静态数据整理自 [PRTS Wiki](https://prts.wiki/)，感谢 MAA 开发团队与 PRTS 维护者。
