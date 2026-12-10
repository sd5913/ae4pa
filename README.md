# Monster Staff Access

**A four-person course project · 2D stealth puzzle**

Carol enters a five-floor monster hotel after her friend Terese sends a plea for help from Room 309. Borrow staff identities, take on the guests’ timed requests, and find a way to get them both out.

**[Play in your browser](https://sd5913.github.io/ae4pa/)** · [English quick start](docs/quick_start_en.md) · [中文玩家指南](docs/player-guide.md)

Use a computer with a keyboard. The first launch downloads the game files.

![Carol faces the alarm-lit door of Room 201 in the monster hotel](https://raw.githubusercontent.com/sd5913/ae4pa/eb95e983d323c291c869d5e10d8f7301ad43e442/docs/qa_evidence/stray_hint_cleanup_20261203/screenshots/201_warning.png)

## The game

- **Borrow staff identities.** Watch staff members and take a Housekeeping, Security, or Manager ID from behind. Equip two IDs and switch which one is active.
- **Learn each guest’s rules.** Five kinds of monsters inspect visitors in different ways. Watch the doors and choose when to stop, wait, or change your ID.
- **Finish timed requests.** Clean the corridor, collect parcels, and approve paperwork to unlock the route upstairs. If time runs out or staff catch you, retry from the checkpoint before accepting the task.

## Controls

| Key | Action |
| --- | --- |
| `A` / `D` or `←` / `→` | Move left / right |
| Left `Shift` | Toggle running |
| `E` / Hold `E` | Talk, use stairs, turn in a task, or complete a prompted action |
| `I` / `Q` | Open the bag and equip an ID / switch active ID |
| `H` / `Esc` | Open investigation notes / pause |

## Run from source

1. Clone the repository and check out the `main` branch.
2. Import the root `project.godot` in **Godot 4.7.2 Standard** and wait for the initial import. The project uses GDScript and the Compatibility renderer.
3. Press **F5** to run `scenes/main.tscn`, then choose **Start Game**. On macOS, you can also open the root `play.command` after installing Godot.

<details>
<summary>Windows test build and web release</summary>

**Windows x64.** Sign in to GitHub and select a branch or pull request in the [Windows build workflow](https://github.com/sd5913/ae4pa/actions/workflows/godot-build.yml). Download the `monster-hotel-windows-x64-<commit>` artifact. Artifacts are kept for 14 days. Extract the full archive, keep `MonsterHotel.exe` and `MonsterHotel.pck` together, then launch the EXE. Godot is not required. Include the SHA from `commit.txt` in test results.

**Web.** The [Godot Web playtest workflow](https://github.com/sd5913/ae4pa/actions/workflows/godot-web.yml) publishes builds from `main` when run manually. The published build’s SHA is in [commit.txt](https://sd5913.github.io/ae4pa/commit.txt). For a local Web export, put `web/loading-hotel.jpg` and `web/loading-icon.png` beside `index.html`, then serve the page over local HTTP.

</details>

## Testing and development

The main route runs from a new game through the rescue at Room 309 to the fifth-floor exit. See [current project status](docs/CURRENT_STATUS.md) for automated checks, playtest records, and platform acceptance.

| For | Start here |
| --- | --- |
| Share playtest feedback | [Game test workbook](outputs/game-test-20261121/游戏测试.xlsx) · [QA and bug records](docs/qa.md) |
| Join development | [Contributor onboarding](docs/onboarding.md) · [A/B/C/D responsibilities](docs/team-plan.md) · [GitHub collaboration](docs/github-collaboration-guide.md) |
| Read design and interfaces | [Game design](docs/game-design.md) · [Shared interfaces](docs/interfaces.md) · [All project docs](docs/README.md) |

---

# 怪物员工通道 · Monster Staff Access

**单人 2D 潜行解谜游戏｜四人课程项目**

深夜，Terese 从怪物旅馆的 309 号房发来求救消息。你将扮演 Carol，借员工身份在五层旅馆里周旋，一边替怪物住客办事，一边寻找带她离开的办法。

**[在浏览器里试玩](https://sd5913.github.io/ae4pa/)** · [中文玩家指南](docs/player-guide.md) · [English quick start](docs/quick_start_en.md)

请使用带键盘的电脑。首次启动需要下载游戏资源。

![Carol 站在怪物旅馆二楼的 201 号房门前，门灯亮起红色警报](https://raw.githubusercontent.com/sd5913/ae4pa/eb95e983d323c291c869d5e10d8f7301ad43e442/docs/qa_evidence/stray_hint_cleanup_20261203/screenshots/201_warning.png)

## 玩法

- **借用员工身份。** 观察员工的朝向，从背后取得保洁、保安或经理工作证。两个装备槽可以同时装两张证件，当前只有一张生效。
- **摸清怪物的规矩。** 五种住客各有自己的检查方式。留意房门的变化，判断什么时候该停步、等候或提前换证。
- **在规定时间内办完委托。** 清理走廊、领取包裹、办理审批，一步步打开上楼的通路。任务超时或被员工发现后，可从接取任务前的检查点重试。

## 操作

| 按键 | 操作 |
| --- | --- |
| `A` / `D` 或 `←` / `→` | 左右移动 |
| 左 `Shift` | 切换跑步 |
| `E` / 长按 `E` | 交谈、上下楼或交付；按提示长按可取证或完成持续工作 |
| `I` / `Q` | 打开背包装备工作证 / 切换当前生效的身份 |
| `H` / `Esc` | 查看调查笔记 / 暂停 |

## 从源码运行

1. 克隆仓库并使用 `main` 分支。
2. 用 **Godot 4.7.2 标准版**导入根目录的 `project.godot`，等待首次资源导入完成。项目使用 GDScript 和 Compatibility 渲染器。
3. 按 **F5** 运行主场景 `scenes/main.tscn`，点击「开始游戏」。macOS 已安装 Godot 时，也可双击根目录的 `play.command`。

<details>
<summary>Windows 测试包与网页版发布</summary>

**Windows x64** 登录 GitHub，在 [Windows 构建工作流](https://github.com/sd5913/ae4pa/actions/workflows/godot-build.yml) 中选择要测试的分支或 PR，下载 `monster-hotel-windows-x64-<commit>` 构建包。产物保留 14 天。完整解压后，将 `MonsterHotel.exe` 和 `MonsterHotel.pck` 留在同一目录，双击 EXE 即可，无需安装 Godot。提交试玩结果时请记录包内 `commit.txt` 的提交 SHA。

**网页版** 由 [Godot Web playtest 工作流](https://github.com/sd5913/ae4pa/actions/workflows/godot-web.yml) 从 `main` 手动发布。线上构建的提交 SHA 见 [commit.txt](https://sd5913.github.io/ae4pa/commit.txt)。在 Godot 编辑器本地导出 Web 时，将 `web/loading-hotel.jpg` 和 `web/loading-icon.png` 放在 `index.html` 同级，再通过本地 HTTP 服务打开。

</details>

## 测试与开发

已接通从新局、309 救援到五楼出口的主线。各版本的自动化结果、真人试玩记录和跨平台验收进度见 [当前项目状态](https://github.com/sd5913/ae4pa/blob/main/docs/CURRENT_STATUS.md)。

| 要做什么 | 入口 |
| --- | --- |
| 记录试玩反馈 | [下载《游戏测试.xlsx》](https://github.com/sd5913/ae4pa/raw/refs/heads/main/outputs/game-test-20261121/%E6%B8%B8%E6%88%8F%E6%B5%8B%E8%AF%95.xlsx) · [在线查看工作簿](outputs/game-test-20261121/游戏测试.xlsx) · [测试与 BUG 记录](docs/qa.md) |
| 加入开发 | [组员接入](docs/onboarding.md) · [A/B/C/D 分工](docs/team-plan.md) · [GitHub 协作](docs/github-collaboration-guide.md) |
| 查设计和接线 | [游戏策划](docs/game-design.md) · [公共接口](docs/interfaces.md) · [文档目录](docs/README.md) |
