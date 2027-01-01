# 図と画像の規則

- 状態遷移はMermaidの`stateDiagram-v2`で示す。Mermaidは本文の`mermaid`コードブロックに直接書き、独自の初期化設定・外部CSS・HTMLタグは使わず、15ノード程度を目安に超える場合は分割する。
- ファイル構成の変更が決まっていれば、tree形式の`diff`で示す。

  ```diff
   src/
   ├── legacy/
  -│   └── auth.ts
   └── auth/
  +    └── auth.ts
  ```

- 画像は本文に`![説明](./image.png)`のように相対パスで参照を置き、本文ファイルと同じ場所から承認された本文と一緒に`gh issue create --body-file <file> --attach ./image.png`で添付する(`--attach`が使えない環境では添付付き投稿を止めて不足を報告し、独自のアップロード処理は行わない)。添付に失敗したら、起票済みかを確認して重複作成を避ける。
