# 本命線

> Ciallo～(∠・ω< )⌒☆
>
> 「只要不放弃，奇迹一定会发生的。」—— Little Busters!

把日常写成可玩的 Galgame。开局写下想抵达的 True End；之后每一天都是一话。

Lucy 是你的搭档——一只猫耳雪女🐱，存档里的观察者，不是女友模拟。路线名、End 提示都由模型解读，应用层不做关键词分流。

## 界面预览

<p align="center">
  <a href="screenshots/win_playing.png">
    <img src="screenshots/win_playing.png" alt="Windows 剧情演出界面" width="100%">
  </a>
</p>

<details>
<summary><strong>Windows</strong></summary>

<p align="center">
  <a href="screenshots/win_start.png"><img src="screenshots/win_start.png" alt="Windows 标题界面" width="48%"></a>
  <a href="screenshots/win_home.png"><img src="screenshots/win_home.png" alt="Windows 首页" width="48%"></a>
  <a href="screenshots/win_choose.png"><img src="screenshots/win_choose.png" alt="Windows 分支选择界面" width="48%"></a>
  <a href="screenshots/win_calendar.png"><img src="screenshots/win_calendar.png" alt="Windows 回想日历" width="48%"></a>
</p>

</details>

<details>
<summary><strong>Android</strong></summary>

<p align="center">
  <a href="screenshots/android_home.jpg"><img src="screenshots/android_home.jpg" alt="Android 标题界面" width="18%"></a>
  <a href="screenshots/android_record.jpg"><img src="screenshots/android_record.jpg" alt="Android 日记记录界面" width="18%"></a>
  <a href="screenshots/android_play.jpg"><img src="screenshots/android_play.jpg" alt="Android 剧情演出界面" width="18%"></a>
  <a href="screenshots/android_choose.jpg"><img src="screenshots/android_choose.jpg" alt="Android 分支选择界面" width="18%"></a>
  <a href="screenshots/android_calendar.jpg"><img src="screenshots/android_calendar.jpg" alt="Android 回想日历" width="18%"></a>
</p>

</details>

## 今晚怎么玩

1. 标题画面选择「开始」，写下你的 True End（一句话的约定，比如"今年一定要修完所有的Bug"）
2. 玩完第 0 话（Lucy 的开场）
3. 「写下今天」→ 生成今日剧情
4. 「回想」里按路线或日历重播已经写下的一话；话够了可以生成今年总集篇

每一话里 Lucy 会为你解读路线走向，给出 End 提示（True End / Normal End / Bad End），并用章节卡、立绘变化、背景切换来演出。剧情中还会出现分支选择，你的选择会被记入存档。

觉得今天写得不对？可以「改写今天」，覆盖重来。

没有填写 API Key 时，会使用可玩的降级剧本——记忆会变薄、Lucy 的立绘会褪色，但日记原文仍会被收下。

## 当前状态

本项目目前处于早期开发阶段，版本为 `0.1.0`，支持运行在 Windows、安卓上。

## 模型设置

模型设置包含三项，保存在本地存档中：

- API Base（OpenAI 兼容，默认 `https://api.deepseek.com`）
- API Key
- Model（默认 `deepseek-v4-flash`）

<details>
<summary>为什么推荐 DeepSeek？</summary>

> 2026年7月31日，DeepSeek发布了v4正式版（deepseek-v4-flash-0731），当我看到它的性能时，十分震惊，随后眩晕瘫坐在椅子上，仿佛看到了原子弹爆炸，缓了好几分钟都不能回过神来。

以上是玩笑，并非 DeepSeek 官方公告，但是DeepSeek确实挺不错的，推荐使用🐋。

</details>

## 数据与隐私

完整存档文件默认只保存在本机：

- Windows：`%APPDATA%\honmeisen\save.json`
- 安卓：应用私有目录 `files/honmeisen/save.json`（清除缓存不会丢；清除应用数据或卸载会丢）

生成剧情时，应用会把约定、日期、心情、近几天的日记摘录与剧情摘要、今日正文发送到你配置的 API Base；生成总集篇时会发送各月摘要。请只使用可信任的 HTTPS 接口。

API Key 当前以明文保存在本地存档中，导出整份存档时也会一并导出。不要公开、提交或转发导出的存档文件。

设置里可以导出 / 导入整份存档（剪贴板；电脑还会尝试写到「文档」）。电脑和手机不会自动同步。

## 准备立绘素材

Lucy 的立绘来自わたおきば「女性17（雪女）」。原始 PNG 不包含在本仓库中，运行前需要自行准备：

1. 阅读わたおきば的[利用规约](https://wataokiba.net/%E5%88%A9%E7%94%A8%E8%A6%8F%E7%B4%84/)
2. 从[女性17（雪女）素材页](https://wataokiba.net/2020/12/04/josei17/)下载素材
3. 将 `josei_17.png`、`josei_17_a.png` 至 `josei_17_h.png` 放入 `assets/sprites/josei_17_yuki/png/`

素材著作权归わたおび所有，不属于本项目代码的授权范围。请勿从本仓库或个人副本再次分发这些素材。

## 从源码运行

需要 Flutter `3.41.9` 或兼容版本（Dart SDK `3.11.5` 或更高兼容版本）。请先完成上面的立绘素材准备。

```bash
flutter pub get
flutter devices
flutter run -d windows
flutter run -d android
```

## 致谢

立绘：わたおきば「女性17（雪女）」；作者：[わたおび](https://wataokiba.net/)。
