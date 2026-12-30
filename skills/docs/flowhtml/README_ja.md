# flowhtml

[English](README.md)

アプリの実際の画面UIを再現し、画面同士の遷移をFigmaやMiro風の無限キャンバスHTMLとして作成する。ビルド不要の自己完結HTMLで、ブラウザから直接開ける。

キャンバスの操作系(パン・ズーム・ノード移動・ミニマップ・最小化できるアウトラインと詳細インスペクタ・テーマ切替)と、ポート分散・長距離アーチ・ラベル衝突を回避するSVG矢印エンジンは同梱のtemplateで固定し、agentは対象アプリの画面再現と遷移データだけを書く。

## 使い方

- 「このアプリの画面遷移を表したFigmaやMiroみたいなcanvasをHTMLで作って」
- 「実際の画面を再現して矢印で繋いだ画面遷移図をHTMLで作って」

## 動作

- 対象アプリのUI実装やスクリーンショットを読み、画面一覧・状態分岐・遷移トリガーを洗い出す。
- `assets/template.html`の`core-style`と`core-runtime`を改変せず、セクション配置・画面アートボードHTML・`canvas-data` JSON・画面再現CSSを埋める。
- 画面内のボタンやメニューへ`data-jump`を設定し、クリックで遷移先画面へズーム移動できるようにする。
- `scripts/check_flowhtml.py`を実行し、`ok`になるまで修正する。チェックを通っていないファイルは成果物として報告しない。
- 生成したHTMLを開いてユーザーに提示する。

## 依存

- `python3`: チェックscript (`scripts/check_flowhtml.py`)の実行に使う。

手順の詳細は[SKILL.md](SKILL.md)を参照。
