// The package's build and tests. `npm run build` writes dist/, which the package.json at the root of the repository
// gives apps: smileyface-feedback.js, an ES module, and smileyface-feedback.iife.js, a script that puts the same on
// window.SmileyfaceFeedback, e.g. for smileyface-feedback-dioxus; both with everything they need, the fonts too.
// The tests run in Chromium and WebKit, Safari's, with Playwright.
import { playwright } from '@vitest/browser-playwright';
import { defineConfig } from 'vitest/config';

export default defineConfig({
	build: {
		lib: {
			entry: 'src/index.ts',
			name: 'SmileyfaceFeedback',
			formats: ['es', 'iife'],
			fileName: (format) => `smileyface-feedback${format === 'iife' ? '.iife' : ''}.js`
		},
		target: 'es2022',
		// The licenses of what the build bundles, modern-screenshot's.
		license: { fileName: 'licenses.md' }
	},
	test: {
		include: ['test/**/*.test.ts'],
		browser: {
			enabled: true,
			headless: true,
			provider: playwright(),
			instances: [{ browser: 'chromium' }, { browser: 'webkit' }]
		}
	}
});
