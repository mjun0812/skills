# mjun-ui-design

[English](README.md)

UIやWebページを作るときのdesign規範と、mjunの好みをまとめる。

`disable-model-invocation: true`のskillである。ユーザーが名前で指定したときだけ実行し、実行中のagentが依頼文から自発的に選ぶことはない。

## 使い方

- `/mjun-ui-design このCLIの紹介ページを作って`
- `/mjun-ui-design 設定画面を見やすくして`

Codexでは`$mjun-ui-design`で指定する。

## 内容

| 場所                  | 書いてあること                                                     |
| --------------------- | ------------------------------------------------------------------ |
| `DESIGN.md`           | 白黒のデザインの規範。色、文字、余白、コンポーネント、文言の決まり |
| `design-preview.html` | 規範の見た目をブラウザで確かめる見本                               |
| `SKILL.md`            | 使い方と、mjunの好み。画面に何を置き、どう見せるかの判断           |

## 動作

- 見た目の案を頼まれたときと、今ある画面の見た目を変えるときは、今の状態と並べたHTMLを`.tmp/`に作り、開いて見せる。
- プロジェクトに独自の`DESIGN.md`があり、内容が食い違う場合は、プロジェクトの`DESIGN.md`に従う。
- 判断に使った規範と好みを、変えた選択と一緒に報告する。

## 規範と好みの変更

- 好みを足すときは、`SKILL.md`に書く。
- 色や寸法を変えるときは、`DESIGN.md`と`design-preview.html`の両方を直す。

## 依存

なし。

## 出典

規範は[shadcn/ui](https://ui.shadcn.com)を参考にした。`design-preview.html`のアイコンは[lucide](https://lucide.dev)(ISC License)と[svgl](https://svgl.app)から取得した。
