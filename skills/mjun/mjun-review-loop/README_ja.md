# mjun-review-loop

[English](README.md)

commit済みの変更を別のagentにレビューさせ、指摘がなくなるまで、修正と再レビューを繰り返す。直すのは呼び出したagentで、レビューするagentはファイルを変更しない。1回だけのレビューには[`self-review`](../../review/self-review/README_ja.md)を、PRに付いたレビューコメントへの対応には[`github-pr-fix`](../../github/github-pr-fix/README_ja.md)を使う。

## 使い方

- 「codexにレビューさせて、指摘がなくなるまで直して」
- 「このPRでレビューloopを回して」

```text
/mjun-review-loop
/mjun-review-loop #123 --reviewer codex
/mjun-review-loop feat/login --spec .mjun/briefs/login.md --max 5
```

次の経路からも使える。

- [`mjun-start`](../mjun-start/README_ja.md): 着手時の質問で、レビューするagentを選ぶ
- [`mjun-implement`](../mjun-implement/README_ja.md): `--external-review`を付ける。PRの作成はloopが終わってから行う
- [`mjun-orchestrate`](../mjun-orchestrate/README_ja.md): workerへの依頼で、このskillか`--external-review`を使うように頼む。レビューするagentはorchestratorが起動する

## 引数

| 引数                           | 動作                                                                                                                                                                         |
| ------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `target`                       | PR番号かbranch名。省略時は現在のbranch                                                                                                                                       |
| `--base <ref>`                 | 初回レビューの起点。省略時はopen PRのbase、無ければdefault branch                                                                                                            |
| `--spec <path>`                | 完了条件を書いたファイル(briefや設計doc)                                                                                                                                     |
| `--reviewer <agent>[:<model>]` | レビューするagent。`scripts/reviewer.sh list`が出力する名前(対応するagentのうちPATHにあるもの)で指定する。省略時は、呼び出したagentがclaudeなら`codex`、それ以外なら`claude` |
| `--max <n>`                    | レビュー回数の上限。既定は3回。依頼が「指摘がなくなるまで」と求めていれば、上限を設けない                                                                                    |

## 動作

- 1回目はbranch全体を、2回目からは前回の依頼より後の差分を、前回の指摘と対応を添えてレビューに出す。同じagentに続けて頼む。
- 依頼の届け方は、動いている場所で決まる。
  - `mjun-orchestrate`のworker: 報告の`NEEDS_AGENT`で依頼文を渡し、orchestratorが中継した結果を受け取る
  - HerdrかRexのpaneの中: 隣のpaneにレビューするagentを起動し、結果をファイルで受け取る。レビューするagentが後片付けを終えるまで待ってから次へ進み、loopが終わったらpaneを閉じる
  - それ以外: 依頼文をユーザーに示し、結果を待つ
- 隣のpaneのagentは、通常の権限設定で起動する。確認の画面で止まったら、ユーザーに伝えて待つ。
- 指摘は、再現のコマンドか、再現できなかった指摘なら発生経路のコードで確かめてから、直すか見送るかを決める。見送った理由は記録し、次のレビューにも渡す。
- 直すたびにcommitする。対象のbranchにopen PRがあればpushもする。
- 指摘が0件になるか、その回の指摘をすべて見送ったら終え、見送った指摘と理由を報告する。その回に直したのが文書とコードのコメントだけなら、直ったことを再現のコマンドで確かめ、レビューし直さずに終える。SKILL.mdやpromptのように動作を変えるファイルの修正は、レビューし直す。上限の回数に達したときと、直したはずの指摘と同じ根本原因の指摘がまた出たときは、残った指摘を示して続けるかを確認する。
- 依頼文、レビュー結果、指摘への対応は`.mjun/evidence/<branch名>/review-loop-<日時>/`に残す。

## 依存

- Skill: [`git-commit`](../../git/git-commit/README_ja.md)
- レビューの手順: [`self-review`](../../review/self-review/README_ja.md)。レビューするagentに、`SKILL.md`のパスを渡して読ませる。このskillと一緒にinstallする必要がある
- レビューするagentが使うskill: [`snapshot-review`](../../review/snapshot-review/README_ja.md)。レビューするagentの側にinstallされている必要がある
- 任意: `herdr`か`rex`のCLIと`jq`(レビューするagentを隣のpaneで動かすときに使う)
- Rexでは`mjun-orchestrate`の`scripts/rex.sh`を相対パスで使うため、`mjun-orchestrate`も一緒にinstallする必要がある
- `git`、`gh`、`zsh`

手順の詳細は[SKILL.md](SKILL.md)を参照。
