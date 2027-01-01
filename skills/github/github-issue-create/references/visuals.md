# 図と画像の規則

- 状態遷移はMermaidの`stateDiagram-v2`で示す。
- ファイル構成の変更が決まっていれば、tree形式の`diff`で示す。

  ```diff
   src/
   ├── legacy/
  -│   └── auth.ts
   └── auth/
  +    └── auth.ts
  ```

- 画像は承認された本文と一緒に`gh issue create`の`--attach`で添付する。添付に失敗したら、起票済みかを確認して重複作成を避ける。
