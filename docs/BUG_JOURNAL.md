# Defects discovered during development

## R1 • Width leaked from the provisional last cluster

* Source before the fix: local commit `4e277bb`. An independent review proposed a counterexample. The original tests checked only visible text.
* At width 2 append `a✈`, read, then append U+FE0F and read again. The visible rows were correct. The widths were [2, 2], expected [1, 2]. A flag produced [3, 2] for `ab🇨🇳` at width 3. Both single-pass and incremental layout used the same accumulator, so comparing those two paths alone could not expose this.
* When a cluster moves across a break, restore the previous row's width before pushing the provisional last row. Check exact row text **and** measured columns in `regression_test.mbt`.
* [Before](../evidence/bugs/vs16-before.log) and [after](../evidence/bugs/vs16-after.log). These are real development failures, separate from the mutation campaign.
