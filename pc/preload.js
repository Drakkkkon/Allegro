const { contextBridge, ipcRenderer } = require('electron');
contextBridge.exposeInMainWorld('allegroDesktop', {
  booted: () => ipcRenderer.send('booted'),
  check: () => ipcRenderer.send('check'),
  restart: () => ipcRenderer.send('restart'),
  openApk: () => ipcRenderer.send('openApk'),
  shellCode: () => ipcRenderer.sendSync('shellCode'),
  installShell: () => ipcRenderer.send('installShell')
});
