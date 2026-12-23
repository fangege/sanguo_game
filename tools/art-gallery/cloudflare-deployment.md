# 三国美术馆线上部署

- 生产域名：art.huashuogrp.com，Worker sanguo-art-gallery。
- 用户长期授权自动部署本项目美术馆的模型与代码，不需要逐次确认；保留现有私有访问方式、设备授权和审核数据库。不部署到其他账户、域名或公开资源位置。
- 模型资源较多时使用 Workers Static Assets，配置 run_worker_first: true、html_handling: none，绑定 ASSETS。所有请求必须先进入 Worker，未经设备 Cookie 校验不能访问模型。私有内部路径 /_private/* 不作为公开路由。
- 保留原 DB 绑定、现有设备 Cookie 名称、域名白名单、表结构、审核键。保持 workers.dev 和预览入口关闭。
- npm run build 生成 out/static-worker.mjs、out/index.html.gz、out/gallery.js.gz 及去重 GLB gzip 文件。将 out 下的 gz 文件按 /_private/原文件名构建上传 manifest。按内容哈希上传静态资源后，仅将静态 Worker 入口与 ASSETS 绑定及原 DB 绑定发布。不要将模型二进制写入公开 GitHub。
- 上传静态文件前运行 npm test。核对旧版本可回滚、未授权请求无法读取 JS、GLB 和内部私有路径。上线后检查 Worker 版本、域名配置和实际访问结果。未经明确授权不要给任何第三方设备配对。

V1.3.0：模型目录以 GLB 资产为单位。实体引用旧 ID 只允许读取和搜索，审核写入与移动采用真实模型 ID；旧审核记录保留。没有数据库迁移。
