# Design Token 模板

> **先看这一行**：下表是 **Web / Electron** 用的 CSS 变量。若目标是原生桌面（WPF/WinForms/Qt/GTK/Tk/Swing），
> **不要**把这套色板与圆角直接搬过去——改映射到系统资源（`SystemColors`、`QPalette`、系统字体、主题强调色），
> 参数改用附一"原生桌面"列（字号 12–13、行高 1.3–1.4、行高 22–28、圆角 2–6、无投影）。
> 对照表见 `templates/platform-flavor.md`。

```css
:root {
  /* ---------- 间距：只用这一套刻度 ---------- */
  --space-1: 4px;
  --space-2: 8px;
  --space-3: 12px;
  --space-4: 16px;
  --space-6: 24px;
  --space-8: 32px;
  --space-12: 48px;
  --space-16: 64px;

  /* ---------- 字号阶梯 ---------- */
  --text-xs: 12px;   /* 辅助、标签 */
  --text-sm: 14px;   /* 正文默认 */
  --text-md: 16px;   /* 正文加强 */
  --text-lg: 20px;   /* 小标题 */
  --text-xl: 24px;   /* 标题 */
  --text-2xl: 32px;  /* 页面标题 */

  --leading-tight: 1.25;
  --leading-normal: 1.6;

  /* ---------- 圆角 ---------- */
  --radius-sm: 4px;
  --radius-md: 8px;
  --radius-lg: 12px;
  --radius-full: 999px;

  /* ---------- 阴影 ---------- */
  --shadow-1: 0 1px 2px rgb(0 0 0 / .06);
  --shadow-2: 0 4px 12px rgb(0 0 0 / .10);
  --shadow-3: 0 12px 32px rgb(0 0 0 / .14);

  /* ---------- 语义色（浅色） ---------- */
  --bg: #ffffff;
  --surface: #f7f8fa;
  --surface-2: #eef1f5;
  --border: #e3e6eb;
  --border-strong: #767f8c;  /* 白底 4.2:1，可作控件边框；#c9cfd8 只有 1.6:1，只能当分割线 */
  --text: #1a1d21;
  --text-secondary: #5b6472;
  --text-disabled: #9aa3b0;

  --primary: #2f6fed;
  --primary-hover: #1f5cd6;
  --primary-active: #1a4fba;
  --primary-soft: #eaf1ff;

  --success: #1a7f4b;
  --success-soft: #e8f5ee;
  --warning: #a35a00;
  --warning-soft: #fdf1e0;
  --danger: #c62828;
  --danger-soft: #fdeaea;

  /* ---------- 尺寸 ---------- */
  --control-h-sm: 28px;
  --control-h-md: 36px;
  --control-h-lg: 44px;
  --touch-target: 44px;
  --content-max: 1280px;
  --sidebar-w: 240px;
}

@media (prefers-color-scheme: dark) {
  :root {
    --bg: #14161a;
    --surface: #1b1e24;
    --surface-2: #23272f;
    --border: #2c313a;
    --border-strong: #3c424d;
    --text: #e8eaee;
    --text-secondary: #a4adba;
    --text-disabled: #6b7480;

    --primary: #5b8ef7;
    --primary-hover: #7aa5ff;
    --primary-soft: #1b2a44;

    --success: #4cc38a;
    --warning: #e0a34a;
    --danger: #f26d6d;

    --shadow-1: 0 1px 2px rgb(0 0 0 / .40);
    --shadow-2: 0 4px 12px rgb(0 0 0 / .50);
  }
}
```

## 使用纪律

- **严禁**散落硬编码色值、字号、间距；一律引用变量。
- 深色模式**必须**独立定义并单独校验对比度，**严禁**简单反色。
- 新增 Token **必须**说明用途；同一用途**严禁**出现两个变量。

## 对比度校验（交付前必做）

| 组合 | 要求 | 浅色实测 | 深色实测 |
|---|---|---|---|
| `--text` on `--bg` | ≥ 4.5:1 | | |
| `--text-secondary` on `--bg` | ≥ 4.5:1 | | |
| `--text` on `--surface` | ≥ 4.5:1 | | |
| `--border` on `--bg` | ≥ 3:1 | | |
| `--primary` on `--bg` | ≥ 3:1（大字/图标） | | |
| 白字 on `--primary` | ≥ 4.5:1 | | |
