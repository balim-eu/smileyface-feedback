// ESLint of the package: JavaScript's recommended rules and TypeScript's with its types, Prettier deciding the
// format (prettier.config.js).
import js from '@eslint/js';
import prettier from 'eslint-config-prettier';
import { defineConfig } from 'eslint/config';
import globals from 'globals';
import ts from 'typescript-eslint';

export default defineConfig(
	{ ignores: ['dist'] },
	js.configs.recommended,
	ts.configs.recommendedTypeChecked,
	prettier,
	{
		languageOptions: {
			globals: globals.browser,
			parserOptions: { projectService: true, tsconfigRootDir: import.meta.dirname }
		}
	},
	{ files: ['*.js'], extends: [ts.configs.disableTypeChecked] }
);
