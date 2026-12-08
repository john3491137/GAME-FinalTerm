# 技能使用紀錄

## DT_SDLC_Skill

- 實際使用 `dt-sdlc` 統籌流程，並參照 `dt`、`sdlc` 子技能規劃需求探索、決策關卡、需求追蹤、實作和交付。
- 可檢查成果：`project-brief.md`、`decision-log.md`、`change-log.md`、`requirements-traceability.md`、`project-state.yaml`。
- 設計關卡已由使用者確認：玩法 E「三張實驗任務卡」、視覺 C「玩具盒微縮景」。

## game-design

- 依教育遊戲設計流程訪談優先權，採平衡權重 L40/E20/M15/A25，猜測懲罰 0.15、認知負荷懲罰 0.10；六款玩法經比較後由使用者選 E。
- 提出三張同狀態視覺稿供比較，使用者選 C。選擇和設計指標記於 `decision-log.md` 與 `visual-directions/OPTIONS.md`。
- 實作三關教學配對、答題閘門、倉庫番、得分與學習進展摘要。

## blender-skills / blender-toolkit

- 使用本機 `blender-toolkit` 技能文件的建模與 Blender 自動化工作流程建議，透過 Blender 5.3 原生 `bpy` Python API 建立可編輯場景、角色、箱子及力學道具。
- 建模腳本：`assets/blender/build_force_assets.py`；正式 Blender 場景：`assets/blender/force_motion_scene.blend`；Godot 模型：`assets/models/prince_force.glb`、`assets/models/force_props.glb`。
- 角色 GLB 含 Blender 關鍵影格動作 `Idle_Breathe` 與 `Push_Reach`，Godot 載入檢查已確認這兩個動畫。
- 三份比較用場景 `.blend` 與 PNG 在 `visual-directions/`。
- 本次以 Blender 背景模式原生流程製作，沒有使用技能提到的 WebSocket 外掛，也沒有宣稱使用 Mixamo 重定向。
