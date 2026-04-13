import { defineConfig } from "tsdown";

export default defineConfig({
	unbundle: true,
	entry: ["src/index.ts"],
	platform: "node",
	root: "./src",
	fixedExtension: false,
	exports: {
		devExports: true,
	},
});
