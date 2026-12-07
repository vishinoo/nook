/** @type {import('@bacons/apple-targets/app.plugin').ConfigFunction} */
module.exports = (config) => ({
  type: 'widget',
  name: 'NookWidgets',
  displayName: 'Nook',
  deploymentTarget: '17.0',
  colors: {
    $widgetBackground: '#cde7b8',
    $accent: '#3b5537',
  },
  // share the App Group with the app (app.json), so the widget can read the game's snapshots
  entitlements: {
    'com.apple.security.application-groups': config.ios.entitlements['com.apple.security.application-groups'],
  },
});
