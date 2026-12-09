# design.md Template

specを磨く過程で決めた判断と、変更範囲の記録。構造 (型、署名、moduleの配置、処理の流れ) は `skeleton.patch` のコードとテストが持つので、ここに文章で写さない。

`## Decisions` には、解決した論点を1件ずつ書く。新しい依存、抽象、設定項目を採用する判断では、より単純な候補 (既存実装や標準機能など) をAlternativesに、その候補では満たせない要求や制約をRationaleに書く。候補間で優劣が決まらず人間が選んだ場合は、そのtrade-offと選択理由を書き、候補の不足を捏造しない。より単純な案や既存の慣例を採らなかった判断と、制約やtrade-offを受け入れた判断の理由は、mjun-implementが実装のcommitの本文に写す。

`## Change Outline` は省かない。承認前に `check_spec_format.sh` が、`skeleton.patch` の触るパスがすべてここにあるかを確かめ、実装のreviewerはdiffのパスがこの範囲に収まるかを照らし合わせる。

```markdown
# Design: <Title>

## Decisions

### <論点>

- Decision: <採択した案>
- Alternatives: <却下した案と、その理由>
- Rationale: <採用理由>
- Owner: human | agent
- Status: tentative <確信度lowで未解消のときだけ書く。解消したら行を消す>
- Evidence: <根拠。repository内のファイルはrootからのパスを `path:line` の形でbacktickに入れ、repository外のものはURLで書く。research/<topic>.md、prototypeの結果、最小実装で分かったことなど。あれば>

## Change Outline

- `<repository rootからのパス>` (新設 | 変更 | 削除): <変更の中身>
```

Change Outlineには、変更対象を1行に1つのパスで、上の形で列挙する。module / directory単位で書き (1ファイルのmoduleはそのファイル)、`skeleton.patch` が触るパスとテストの置き場も含める。承認前に `check_spec_format.sh` が、変更と削除のパスが実在し、新設のパスがまだ無いことと、他のactiveなspecのChange Outlineとパスが重ならないことを確かめる。
