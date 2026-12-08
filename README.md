# 小王子與力學倉庫番

國小五年級自然科學「力與運動」三關教育遊戲。玩法採「三張實驗任務卡」，視覺採「玩具盒微縮景」。

## 執行

- Godot 專案：使用 Godot 4.7.2 開啟本資料夾的 `project.godot`。
- 操作：方向鍵或畫面方向按鈕移動；按 Z 復原、R 重置；推箱遵守只能推、一次一箱規則。
- Web build：`docs/index.html`，可部署到 GitHub Pages。

## 交付內容

- Godot 專案：`project.godot`、場景、腳本、字型、GLB 模型與 Web 匯出。
- Blender 可編輯正式場景：`assets/blender/force_motion_scene.blend`；建模腳本：`assets/blender/build_force_assets.py`。
- 正式角色模型：`assets/models/prince_force.glb`，含 `Idle_Breathe` 和 `Push_Reach` 關鍵影格動畫；配件模型：`assets/models/force_props.glb`。
- 三款視覺比較圖和可編輯場景：`visual-directions/OPTIONS.md`、`visual-directions/*.blend`、`visual-directions/renders/*.png`。
- 專案過程、決策與技能紀錄見本目錄的 Markdown/YAML 文件。

## 教學與遊戲流程

每關先完成 3 題互動單元，答對後開放該關倉庫番。三關主題依序為力的種類、力的測量、力的應用；各關記分，結尾比較學習成果。進度存在瀏覽器本機。

自動檢查：`Godot --headless --path . --script res://scripts/verify_flow.gd`。

## 網頁版本

網頁檔案由 **Godot 4.7.2** Web 匯出器產生，使用 WebAssembly、JavaScript 和 PCK 遊戲包。GitHub Actions 部署已成功，公開首頁回應 HTTP 200：<https://john3491137.github.io/GAME-FinalTerm/>。部署執行紀錄：[GitHub Actions](https://github.com/john3491137/GAME-FinalTerm/actions/runs/48063905573)。工作流程檔為 `.github/workflows/deploy-pages.yml`。

## 技能使用

查看 [SKILLS_USED.md](SKILLS_USED.md)、[決策紀錄](decision-log.md)、[需求追蹤](requirements-traceability.md)。
