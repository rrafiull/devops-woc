const js = require('@eslint/js');
const globals = require('globals');

module.exports = [
    { ignores: ['coverage/', 'uploads/'] },
    js.configs.recommended,
    {
        files: ['**/*.js'],
        languageOptions: { sourceType: 'commonjs', globals: globals.node }
    },
    {
        files: ['test/**/*.js'],
        languageOptions: { globals: globals.mocha }
    },
    {
        files: ['public/**/*.js'],
        languageOptions: { sourceType: 'script', globals: globals.browser },
        // deleteFile is called from an onclick attribute in the page
        rules: { 'no-unused-vars': ['error', { varsIgnorePattern: '^deleteFile$' }] }
    }
];
