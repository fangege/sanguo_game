# 三国美术馆 V1.9.1 · 英雄纪元兵种

在已配对设备上打开「英雄纪元 → 兵种」。本版直接使用 Windows 游戏 M5.19.5 随附的独立 GLB。游戏内动作由节点驱动，美术馆展示静态姿势。点「配色对比」可以复制当前模型并独立调色。打开两个模型后，点「左右对比」可分别观察两种兵种。

| 模型 | 来源 | 三角面 | 调色组 |
| --- | --- | ---: | ---: |
| [HEX-037 骑士 · 重骑兵](https://art.huashuogrp.com/#HEX-037) | Knight.glb | 11,658 | 19 |
| [HEX-038 盾兵 · 剑盾步兵](https://art.huashuogrp.com/#HEX-038) | Shield.glb | 5,720 | 10 |

旧共用模型 HEX-016 和 HEX-020 保留。新条目仅列英雄纪元，主色优先显示，首视角分别避开枪杆遮脸和剑盾重叠。无游戏规则、设备授权和审核数据迁移。

## 回归结果

- 核对原 189 份压缩资产与上版一致。验证 191 个主模型路由逐字节匹配、旧引用可读、跨域写入拒绝、设备失效及内部资源路径拦截。
- 全部 191 个 GLB 可载入、调色和还原。Chromium WebGL 验证两条目录、按名称搜索、独立调色、左侧像素不变、恢复原色以及两模型并排查看。
- 生产版本 V1.9.1 全量生效。确认生产 Worker 代码一致，域名、DB 和 ASSETS 绑定不变。未授权测试覆盖首页、前端脚本、两份 GLB、赤阙城、私有压缩资源和审核历史。模型与脚本返回 401，响应正文为空。保留现有配对，未在生产端新增设备或写测试审核。
- 带权限的渲染、文件读取与审核流程在本地验证，未用用户的已配对浏览器重测线上画面。

## 重建

保留原 189 份私有模型，另将 Knight.glb、Shield.glb 分别复制为 assets/HEX-037.glb 和 assets/HEX-038.glb。命令在 tools/art-gallery 下执行。浏览器测试可通过 CHROMIUM_PATH 指定 Chromium。

```sh
node register-hero-guard.mjs
npm run build
node manifest.mjs
node worker-test.mjs
node static-worker-test.mjs
npm run test:hero-guard
```

离线版 Sanguo-Gallery-V1.9.1.html 的 SHA-256 为 `1158fea78dd611c7a67fb0f4d759dbe4b76fe050f86921f6e9581c2e77142a24`。离线文件包含完整馆藏，仅限私有保存，不能公开托管。
