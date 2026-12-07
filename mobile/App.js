import { useEffect, useMemo, useRef } from 'react';
import { AppState } from 'react-native';
import { StatusBar } from 'expo-status-bar';
import { SafeAreaProvider, SafeAreaView } from 'react-native-safe-area-context';
import { WebView } from 'react-native-webview';
import { ExtensionStorage } from '@bacons/apple-targets';
import GAME_HTML from './game/gameHtml';

// Must match app.json (ios.entitlements) and targets/widget/NookWidgets.swift
const APP_GROUP = 'group.com.vishnukrish.nook';
const FRAME = '#cde7b8';
const storage = new ExtensionStorage(APP_GROUP);

/**
 * The whole game is one HTML page (mockup/look.html) running offline in a web view.
 * This file only connects it to the phone:
 *  - hands it the saved game when it starts (window.NOOK_SAVE)
 *  - stores the saves it sends back, in the shared App Group so the widget can see them
 *  - stores the widget pictures and asks iOS to refresh the widget
 */
export default function App() {
  const web = useRef(null);
  const lastWidgetReload = useRef(0);

  const boot = useMemo(() => {
    const saved = storage.get('save');
    return `window.NOOK_APP=true;${saved ? `window.NOOK_SAVE=${saved};` : ''}true;`;
  }, []);

  // save right away whenever the app is sent to the background
  useEffect(() => {
    const sub = AppState.addEventListener('change', (state) => {
      if (state !== 'active') web.current?.injectJavaScript('window.nookSaveNow&&window.nookSaveNow();true;');
    });
    return () => sub.remove();
  }, []);

  function onMessage(event) {
    let msg;
    try { msg = JSON.parse(event.nativeEvent.data); } catch { return; }
    if (msg.type !== 'save') return;
    if (msg.state) storage.set('save', msg.state);
    if (msg.widget) {
      for (const size of ['small', 'medium', 'large']) {
        const dataUrl = msg.widget[size];
        if (dataUrl) storage.set(`img-${size}`, dataUrl.slice(dataUrl.indexOf(',') + 1));
        delete msg.widget[size];
      }
      storage.set('widget', JSON.stringify(msg.widget));
      // iOS rations widget refreshes; once a minute is plenty
      if (Date.now() - lastWidgetReload.current > 60000) {
        lastWidgetReload.current = Date.now();
        ExtensionStorage.reloadWidget();
      }
    }
  }

  return (
    <SafeAreaProvider>
      <StatusBar style="dark" />
      <SafeAreaView edges={['top']} style={{ flex: 1, backgroundColor: FRAME }}>
        <WebView
          ref={web}
          source={{ html: GAME_HTML, baseUrl: '' }}
          originWhitelist={['*']}
          injectedJavaScriptBeforeContentLoaded={boot}
          onMessage={onMessage}
          style={{ flex: 1, backgroundColor: FRAME }}
          containerStyle={{ backgroundColor: FRAME }}
          scrollEnabled={false}
          bounces={false}
          overScrollMode="never"
          contentInsetAdjustmentBehavior="never"
          automaticallyAdjustContentInsets={false}
          allowsLinkPreview={false}
          dataDetectorTypes="none"
          textInteractionEnabled={false}
          allowsInlineMediaPlayback
          webviewDebuggingEnabled={__DEV__}
        />
      </SafeAreaView>
    </SafeAreaProvider>
  );
}
