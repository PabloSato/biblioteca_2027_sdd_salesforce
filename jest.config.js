const { jestConfig } = require("@salesforce/sfdx-lwc-jest/config");

module.exports = {
  ...jestConfig,
  moduleNameMapper: {
    ...jestConfig.moduleNameMapper,
    "^c/libraryTheme$":
      "<rootDir>/force-app/main/default/lwc/libraryTheme/libraryTheme.css"
  },
  modulePathIgnorePatterns: ["<rootDir>/.localdevserver"]
};
