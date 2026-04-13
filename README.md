# Bug reproduction

This repository illustrates a problem found when building in a monorepo with
turborepo and pnpm.

There are two packages:

- `packages/build-tool` produces a tool `mytool`, that does codegen or something
- `packages/app` depends on build-tool, and uses `mytool` during its build phase

The app is built with a Dockerfile using `turbo prune --docker`, following
[the docs](https://turborepo.dev/docs/guides/tools/docker)

## The problem

During the json only phase, only the `package.json` are present, but no source
file. As such, during the install of `app`, pnpm refuses to add an entry for
`mytool` in `node_modules/.bin`. The second phase during `turbo build` will
therefore fail

Since the file in `.bin` is not the actual contents but just a shim to it (from
what I understand, other package managers make it a symlink, but pnpm makes a
shell shim), we can resolve the problem by creating a fake `src/index.ts` in the
`json` folder, just to make pnpm happy. The pointed-to file will then be
replaced during the full copy.

## To reproduce

Run `docker build .` and see it fail, then uncomment lines 24-25 for the fix to
make it work.

Alternatively, run `turbo prune app --docker`, go to `out/json` and run
`pnpm install` to see the error message

## Desired fix

Rather than fixing it on the consuming package side by hunting for the bin
entries in package dependencies, I would like the prune command to inspect the
"bin" field of all package.json found, and for each entry in it touch a fake
file. There is no need for it to contain anything, just to be present so that
pnpm agrees to generate the shim.
