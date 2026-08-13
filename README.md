# `deno pack` drops `[Symbol.asyncDispose]` from the generated `.d.ts`

```sh
# Transpile and pack it
deno pack --no-source-maps --output package.tgz
# Print the mod.d.ts content
tar -xzOf package.tgz package/mod.d.ts
```

Original file:

```ts
export class Resource {
  ping(): void {}

  async [Symbol.asyncDispose](): Promise<void> {}
}
```

The generated `mod.d.ts` is missing the `[Symbol.asyncDispose]` method:

```ts
export declare class Resource {
  ping(): void;
}
```

## LLM generated analysis below


The emitted `mod.js` does contain it, so consumers fail to typecheck on
`await using` with `TS2851` even though disposal works at runtime.

`tsc --declaration`, including under `--isolatedDeclarations`, preserves it:

```ts
export declare class Resource {
    ping(): void;
    [Symbol.asyncDispose](): Promise<void>;
}
```

`Symbol.dispose` is dropped the same way.

## Cause

`valid_prop_name` in deno_graph `src/fast_check/transform_dts.rs` drops any class
member whose computed key is not a literal or a bare identifier. `Expr::Member`
(`Symbol.asyncDispose`) hits the `None` arm, so the member is removed. Added in
deno_graph#522 to stop `[Symbol.for("...")]` from emitting invalid ambient
declarations; well-known symbols are `unique symbol` and are legal there.

## Workarounds

Bind the symbol to an identifier, which `valid_prop_name` keeps:

```ts
export const ASYNC_DISPOSE: typeof Symbol.asyncDispose = Symbol.asyncDispose;

export class Resource {
  async [ASYNC_DISPOSE](): Promise<void> {}
}
```

Or merge in the interface, which is emitted verbatim:

```ts
export interface Resource extends AsyncDisposable {}
export class Resource { /* ... */ }
```

Note that `class Resource implements AsyncDisposable` does **not** work: the
`implements` clause is emitted but adds no members, so the generated `.d.ts`
itself errors with `TS2420`.

## Related

- jsr-io/jsr#1179 (open) — same bug reported for `Symbol.dispose`
- deno_graph#518 / #522 — the change that introduced the behaviour
