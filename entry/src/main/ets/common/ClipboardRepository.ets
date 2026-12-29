import { Context, bundleManager } from '@kit.AbilityKit';
import { BusinessError, pasteboard } from '@kit.BasicServicesKit';
import { dataShare, distributedKVStore, preferences } from '@kit.ArkData';
import { fileIo } from '@kit.CoreFileKit';
import { distributedDeviceManager } from '@kit.DistributedServiceKit';
import { connection } from '@kit.NetworkKit';

const BUNDLE_NAME: string = 'com.example.crossdeviceime';
const STORE_ID: string = 'cross_device_clipboard';
const HISTORY_KEY_PREFIX: string = 'clipboard_';
const DEVICE_META_KEY: string = 'device_meta';
const SHARED_CACHE_FILE_NAME: string = 'cross_device_clipboard_cache.json';
const SHARED_CACHE_PREFERENCES_NAME: string = 'cross_device_clipboard_cache';
const SHARED_CACHE_PREFERENCES_KEY: string = 'cache';
const SHARED_CACHE_PROXY_URI: string = 'datashareproxy://com.example.crossdeviceime/cross_device_clipboard_cache';
const SHARED_CACHE_PROXY_CHUNK_PREFIX: string = `${SHARED_CACHE_PROXY_URI}/chunk_`;
const SHARED_CACHE_PROXY_LEGACY_CHUNK_PREFIX: string = `${SHARED_CACHE_PROXY_URI}_chunk_`;
const SHARED_CACHE_PROXY_CHUNK_SIZE: number = 1024;

export interface ClipboardItem {
  id: string;
  text: string;
  source: string;
  remote: boolean;
  timestamp: number;
  deviceId: string;
  deviceName: string;
  address: string;
}

export interface ClipboardDevice {
  networkId: string;
  deviceName: string;
  deviceType: string;
  address: string;
  isLocal: boolean;
}

interface StoredClipboardItem {
  id: string;
  text: string;
  timestamp: number;
  deviceId: string;
  deviceName: string;
  address: string;
}

interface StoredDeviceMeta {
  bundleName: string;
  deviceName: string;
  address: string;
  updatedAt: number;
}

interface BundleSignatureInfo {
  appIdentifier?: string;
}

interface BundleIdentifierInfo {
  signatureInfo?: BundleSignatureInfo;
}

interface CachedDeviceHistory {
  networkId: string;
  items: Array<ClipboardItem>;
}

interface ClipboardCache {
  devices: Array<ClipboardDevice>;
  localHistory: Array<ClipboardItem>;
  deviceHistories: Array<CachedDeviceHistory>;
  updatedAt: number;
}

interface SharedCacheProxyManifest {
  version: number;
  updatedAt: number;
  chunkCount: number;
}

interface DeviceStateChangeEvent {
  action: distributedDeviceManager.DeviceStateChange;
  device: distributedDeviceManager.DeviceBasicInfo;
}

type ClipboardListener = () => void;

class ClipboardRepositoryImpl {
  private systemPasteboard: pasteboard.SystemPasteboard = pasteboard.getSystemPasteboard();
  private remoteListeners: Array<ClipboardListener> = [];
  private history: Array<ClipboardItem> = [];
  private devices: Array<ClipboardDevice> = [];
  private lastError: string = '';
  private context: Context | undefined;
  private storageContext: Context | undefined;
  private readyPromise: Promise<void> | undefined;
  private deviceManager: distributedDeviceManager.DeviceManager | undefined;
  private kvManager: distributedKVStore.KVManager | undefined;
  private kvStore: distributedKVStore.DeviceKVStore | undefined;
  private sharedCachePath: string = '';
  private sharedCache: ClipboardCache | undefined;
  private sharedPreferences: preferences.Preferences | undefined;
  private sharedDataProxy: dataShare.DataProxyHandle | undefined;
  private localDevice: ClipboardDevice | undefined;
  private syncQueue: Promise<void> = Promise.resolve();
  private syncResolve: (() => void) | undefined;
  private syncTimer: number | undefined;
  private pasteboardListenersRegistered: boolean = false;
  private dataListenerRegistered: boolean = false;
  private initializedSuccessfully: boolean = false;
  private sequence: number = 0;
  private primaryProcess: boolean = false;
  private appIdentifier: string = '';
  private devicesRefreshQueue: Promise<void> = Promise.resolve();
  private cacheRefreshQueue: Promise<void> = Promise.resolve();
  private pasteboardWriteQueue: Promise<boolean> = Promise.resolve(true);

  private dispatchRemoteUpdate: () => void = (): void => {
    void this.readLatest(true);
    this.notifyListeners();
  };

  private dispatchPasteboardUpdate: () => void = (): void => {
    void this.captureLocalPasteboard();
  };

  private dispatchDataChange: (notification: distributedKVStore.ChangeNotification) => void =
    (_notification: distributedKVStore.ChangeNotification): void => {
      void this.refreshDevices();
      if (this.primaryProcess) {
        void this.refreshSharedCache();
      }
      this.notifyListeners();
    };

  private dispatchDeviceStateChange: (event: DeviceStateChangeEvent) => void = (_event): void => {
    void this.refreshDevices();
    this.notifyListeners();
  };

  private dispatchSyncComplete: (result: Array<[string, number]>) => void =
    (result: Array<[string, number]>): void => {
      const resolve: (() => void) | undefined = this.syncResolve;
      this.syncResolve = undefined;
      if (this.syncTimer !== undefined) {
        clearTimeout(this.syncTimer);
        this.syncTimer = undefined;
      }
      if (resolve) {
        resolve();
      }
    };

  public initialize(context: Context, primaryProcess: boolean = false): Promise<void> {
    if (this.readyPromise && this.context === context) {
      return this.readyPromise;
    }
    this.context = context;
    this.primaryProcess = primaryProcess;
    this.readyPromise = this.prepare(context);
    return this.readyPromise;
  }

  public subscribeRemoteUpdates(listener: ClipboardListener): void {
    if (this.remoteListeners.indexOf(listener) === -1) {
      this.remoteListeners.push(listener);
    }
  }

  public unsubscribeRemoteUpdates(listener: ClipboardListener): void {
    const index: number = this.remoteListeners.indexOf(listener);
    if (index >= 0) {
      this.remoteListeners.splice(index, 1);
    }
  }

  public async readLatest(remote: boolean): Promise<ClipboardItem | undefined> {
    try {
      const data: pasteboard.PasteData = await this.systemPasteboard.getData();
      data.pasteStart();
      const text: string = data.getPrimaryText() || '';
      data.pasteComplete();
      if (text.length === 0) {
        this.lastError = '剪贴板中没有可插入的文本';
        return undefined;
      }
      const now: number = Date.now();
      const device: ClipboardDevice | undefined = this.localDevice;
      const item: ClipboardItem = {
        id: `${now}-${remote ? 'remote' : 'local'}`,
        text: text,
        source: remote ? '系统跨设备剪贴板 · 当前内容' : '当前设备 · 系统剪贴板',
        remote: remote,
        timestamp: now,
        deviceId: remote ? '' : (device ? device.networkId : ''),
        deviceName: remote ? '其他设备' : (device ? device.deviceName : '当前设备'),
        address: device ? device.address : ''
      };
      this.remember(item);
      this.lastError = '';
      return item;
    } catch (error) {
      const err = error as BusinessError;
      this.lastError = err.code === 201
        ? '剪贴板访问被拒绝，请在输入法设置中开启完整体验模式'
        : `读取剪贴板失败：${err.message}`;
      console.error(`Failed to read clipboard. Code: ${err.code}, message: ${err.message}`);
      return undefined;
    }
  }

  public writeText(text: string): Promise<boolean> {
    this.pasteboardWriteQueue = this.pasteboardWriteQueue.then(
      (): Promise<boolean> => this.writeTextNow(text),
      (): Promise<boolean> => this.writeTextNow(text)
    );
    return this.pasteboardWriteQueue;
  }

  private async writeTextNow(text: string): Promise<boolean> {
    if (text.trim().length === 0) {
      this.lastError = '请输入要同步的文本';
      return false;
    }
    try {
      await this.ensureReady();
      const data: pasteboard.PasteData = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
      const property: pasteboard.PasteDataProperty = data.getProperty();
      property.shareOption = pasteboard.ShareOption.LOCALDEVICE;
      data.setProperty(property);
      await this.systemPasteboard.setData(data);
      this.lastError = '';
      return true;
    } catch (error) {
      const err = error as BusinessError;
      this.lastError = `写入剪贴板失败：${err.message}`;
      console.error(`Failed to write clipboard. Code: ${err.code}, message: ${err.message}`);
      return false;
    }
  }

  public async refresh(): Promise<void> {
    try {
      await this.ensureReady();
      if (!this.initializedSuccessfully) {
        if (this.lastError.length === 0) {
          this.lastError = '分布式剪贴板尚未完成授权或初始化';
        }
        return;
      }
      if (!this.primaryProcess) {
        await this.loadSharedCache();
        if (this.sharedCache) {
          this.devices = this.sharedCache.devices.slice();
          this.lastError = '';
          return;
        }
      }
      await this.refreshDevices();
      await this.syncRemoteDevices();
      this.lastError = '';
    } catch (error) {
      const err = error as BusinessError;
      this.lastError = this.formatDistributedError(err);
      console.error(`Failed to refresh distributed clipboard. Code: ${err.code}, message: ${err.message}`);
    }
  }

  public getHistory(): Array<ClipboardItem> {
    return this.history.slice();
  }

  public async getLocalHistory(): Promise<Array<ClipboardItem>> {
    try {
      await this.ensureReady();
      const local: ClipboardDevice | undefined = this.localDevice;
      if (!local || !this.kvStore) {
        if (!this.primaryProcess) {
          await this.loadSharedCache();
          return this.sharedCache ? this.sharedCache.localHistory.slice() : this.history.slice();
        }
        return this.history.slice();
      }
      const entries: Array<distributedKVStore.Entry> = await this.kvStore.getEntries(local.networkId, HISTORY_KEY_PREFIX);
      const result: Array<ClipboardItem> = this.parseEntries(entries, false, local);
      if (this.primaryProcess) {
        void this.refreshSharedCache();
      } else if (result.length === 0) {
        await this.loadSharedCache();
        return this.sharedCache ? this.sharedCache.localHistory.slice() : result;
      }
      return result;
    } catch (error) {
      const err = error as BusinessError;
      this.lastError = this.formatDistributedError(err);
      if (!this.primaryProcess) {
        await this.loadSharedCache();
        this.lastError = '';
        return this.sharedCache ? this.sharedCache.localHistory.slice() : this.history.slice();
      }
      return this.history.slice();
    }
  }

  public async getDeviceHistory(networkId: string): Promise<Array<ClipboardItem>> {
    try {
      await this.ensureReady();
      let cachedItems: Array<ClipboardItem> = [];
      if (!this.primaryProcess) {
        await this.loadSharedCache();
        const cached: CachedDeviceHistory | undefined = this.sharedCache?.deviceHistories.find(
          (history: CachedDeviceHistory): boolean => history.networkId === networkId
        );
        if (cached) {
          cachedItems = cached.items.slice();
        }
      }
      if (!this.kvStore) {
        if (!this.primaryProcess) {
          return cachedItems;
        }
        return [];
      }
      await this.syncDevices([networkId], distributedKVStore.SyncMode.PUSH_PULL);
      let entries: Array<distributedKVStore.Entry> = [];
      for (let attempt: number = 0; attempt < 3; attempt++) {
        if (attempt > 0) {
          await this.waitForSync(400);
        }
        entries = await this.kvStore.getEntries(networkId, HISTORY_KEY_PREFIX);
        if (entries.length > 0 && attempt > 0) {
          break;
        }
      }
      const device: ClipboardDevice | undefined = this.devices.find((item: ClipboardDevice): boolean => {
        return item.networkId === networkId;
      });
      const result: Array<ClipboardItem> = this.parseEntries(entries, true, device);
      if (this.primaryProcess) {
        if (result.length === 0) {
          await this.loadSharedCache();
        }
        const cached: CachedDeviceHistory | undefined = this.sharedCache?.deviceHistories.find(
          (history: CachedDeviceHistory): boolean => history.networkId === networkId
        );
        await this.refreshSharedCache(networkId, result);
        return result.length > 0 ? result : (cached ? cached.items.slice() : result);
      } else if (result.length === 0) {
        await this.loadSharedCache();
        const cached: CachedDeviceHistory | undefined = this.sharedCache?.deviceHistories.find(
          (history: CachedDeviceHistory): boolean => history.networkId === networkId
        );
        return cached ? cached.items.slice() : result;
      }
      return result;
    } catch (error) {
      const err = error as BusinessError;
      this.lastError = this.formatDistributedError(err);
      if (!this.primaryProcess) {
        await this.loadSharedCache();
        const cached: CachedDeviceHistory | undefined = this.sharedCache?.deviceHistories.find(
          (history: CachedDeviceHistory): boolean => history.networkId === networkId
        );
        if (cached) {
          this.lastError = '';
          return cached.items.slice();
        }
      }
      return [];
    }
  }

  public async getDevices(): Promise<Array<ClipboardDevice>> {
    try {
      await this.ensureReady();
      if (!this.primaryProcess) {
        await this.loadSharedCache();
        if (this.sharedCache) {
          this.devices = this.sharedCache.devices.slice();
          if (this.devices.some((device: ClipboardDevice): boolean => !device.isLocal)) {
            return this.devices.slice();
          }
        }
      }
      await this.refreshDevices();
      if (!this.primaryProcess && this.devices.filter((device: ClipboardDevice): boolean => !device.isLocal).length === 0) {
        await this.loadSharedCache();
        if (this.sharedCache) {
          this.devices = this.sharedCache.devices.slice();
        }
      }
    } catch (error) {
      const err = error as BusinessError;
      this.lastError = this.formatDistributedError(err);
    }
    return this.devices.slice();
  }

  public getLocalDevice(): ClipboardDevice | undefined {
    return this.localDevice;
  }

  public getLastError(): string {
    return this.lastError;
  }

  private async prepare(context: Context): Promise<void> {
    try {
      this.storageContext = context.getApplicationContext();
      this.sharedCachePath = `${this.storageContext.filesDir}/${SHARED_CACHE_FILE_NAME}`;
      this.deviceManager = distributedDeviceManager.createDeviceManager(BUNDLE_NAME);
      const localNetworkId: string = this.deviceManager.getLocalDeviceNetworkId();
      const localName: string = this.deviceManager.getLocalDeviceName();
      const localType: number = this.deviceManager.getLocalDeviceType();
      const localAddress: string = this.getLocalAddress();
      this.localDevice = {
        networkId: localNetworkId,
        deviceName: localName || '当前设备',
        deviceType: `${localType}`,
        address: localAddress,
        isLocal: true
      };

      this.kvManager = distributedKVStore.createKVManager({
        bundleName: BUNDLE_NAME,
        context: context
      });
      this.kvStore = await this.kvManager.getKVStore<distributedKVStore.DeviceKVStore>(STORE_ID, {
        createIfMissing: true,
        encrypt: true,
        backup: false,
        autoSync: false,
        kvStoreType: distributedKVStore.KVStoreType.DEVICE_COLLABORATION,
        securityLevel: distributedKVStore.SecurityLevel.S2
      });
      try {
        const bundleInfo: BundleIdentifierInfo = await bundleManager.getBundleInfoForSelf(
          bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION |
          bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_SIGNATURE_INFO
        ) as BundleIdentifierInfo;
        this.appIdentifier = bundleInfo.signatureInfo?.appIdentifier || '';
      } catch (error) {
        console.info(`Application identifier unavailable: ${JSON.stringify(error)}`);
      }

      if (!this.dataListenerRegistered) {
        this.kvStore.on('dataChange', distributedKVStore.SubscribeType.SUBSCRIBE_TYPE_ALL, this.dispatchDataChange);
        this.kvStore.on('syncComplete', this.dispatchSyncComplete);
        this.dataListenerRegistered = true;
      }
      if (!this.pasteboardListenersRegistered) {
        this.systemPasteboard.on('update', this.dispatchPasteboardUpdate);
        this.systemPasteboard.onRemoteUpdate(this.dispatchRemoteUpdate);
        this.pasteboardListenersRegistered = true;
      }
      try {
        this.deviceManager.on('deviceStateChange', this.dispatchDeviceStateChange);
      } catch (error) {
        console.info(`Device state listener unavailable: ${JSON.stringify(error)}`);
      }

      await this.publishLocalMeta();
      await this.refreshDevices();
      await this.syncRemoteDevices();
      this.initializedSuccessfully = true;
      this.lastError = '';
      if (this.primaryProcess) {
        await this.refreshSharedCache();
      } else {
        await this.loadSharedCache();
      }
      console.info(`CrossDeviceIME distributed clipboard ready, devices=${this.devices.length}`);
      this.notifyListeners();
    } catch (error) {
      this.initializedSuccessfully = false;
      const err = error as BusinessError;
      this.lastError = this.formatDistributedError(err);
      console.error(`Failed to initialize distributed clipboard. Code: ${err.code}, message: ${err.message}`);
    }
  }

  private async ensureReady(): Promise<void> {
    if (this.readyPromise) {
      await this.readyPromise;
    }
    if (!this.initializedSuccessfully && this.context) {
      this.readyPromise = this.prepare(this.context);
      await this.readyPromise;
    }
  }

  private async loadSharedCache(): Promise<void> {
    if (this.sharedCachePath.length === 0) {
      return;
    }
    if (!this.primaryProcess && await this.loadDataProxyCache()) {
      return;
    }
    let loaded: boolean = false;
    try {
      if (await fileIo.access(this.sharedCachePath)) {
        const value: string = await fileIo.readText(this.sharedCachePath);
        if (value.length > 0) {
          this.sharedCache = JSON.parse(value) as ClipboardCache;
          loaded = true;
        }
      }
    } catch (error) {
      console.info(`Shared clipboard cache read failed: ${JSON.stringify(error)}`);
    }
    if (loaded || !this.storageContext) {
      return;
    }
    try {
      const proxy: dataShare.DataProxyHandle = await this.getSharedDataProxy();
      const results: Array<dataShare.DataProxyGetResult> = await proxy.get(
        [SHARED_CACHE_PROXY_URI],
        { type: dataShare.DataProxyType.SHARED_CONFIG }
      );
      const proxyValue = results.length > 0 ? results[0].value : undefined;
      if (typeof proxyValue === 'string' && proxyValue.length > 0) {
        this.sharedCache = JSON.parse(proxyValue) as ClipboardCache;
        loaded = true;
      }
    } catch (error) {
      console.info(`Shared clipboard data proxy read failed: ${JSON.stringify(error)}`);
    }
    if (loaded) {
      return;
    }
    try {
      const preferencesStore: preferences.Preferences = await this.getSharedPreferences();
      const value = await preferencesStore.get(SHARED_CACHE_PREFERENCES_KEY, '');
      if (typeof value === 'string' && value.length > 0) {
        this.sharedCache = JSON.parse(value) as ClipboardCache;
      }
    } catch (error) {
      console.info(`Shared clipboard preferences read failed: ${JSON.stringify(error)}`);
    }
  }

  private async loadDataProxyCache(): Promise<boolean> {
    try {
      const proxy: dataShare.DataProxyHandle = await this.getSharedDataProxy();
      const results: Array<dataShare.DataProxyGetResult> = await proxy.get(
        [SHARED_CACHE_PROXY_URI],
        { type: dataShare.DataProxyType.SHARED_CONFIG }
      );
      const proxyValue = results.length > 0 ? results[0].value : undefined;
      if (typeof proxyValue === 'string' && proxyValue.length > 0) {
        const manifest = JSON.parse(proxyValue) as SharedCacheProxyManifest;
        if (manifest.chunkCount > 0) {
          const chunkPrefix: string = manifest.version === 2
            ? `${SHARED_CACHE_PROXY_LEGACY_CHUNK_PREFIX}${manifest.updatedAt}_`
            : SHARED_CACHE_PROXY_CHUNK_PREFIX;
          const chunkUris: Array<string> = [];
          for (let index: number = 0; index < manifest.chunkCount; index++) {
            chunkUris.push(`${chunkPrefix}${index}`);
          }
          const chunkResults: Array<dataShare.DataProxyGetResult> = await proxy.get(
            chunkUris,
            { type: dataShare.DataProxyType.SHARED_CONFIG }
          );
          let serializedCache: string = '';
          for (let index: number = 0; index < chunkUris.length; index++) {
            const chunkByUri: dataShare.DataProxyGetResult | undefined = chunkResults.find(
              (item: dataShare.DataProxyGetResult): boolean => item.uri === chunkUris[index]
            );
            const chunk: dataShare.DataProxyGetResult | undefined = chunkByUri ?? chunkResults[index];
            if (chunk?.result === dataShare.DataProxyErrorCode.SUCCESS && typeof chunk.value === 'string') {
              serializedCache += chunk.value;
            }
          }
          if (serializedCache.length > 0) {
            const cache: ClipboardCache = JSON.parse(serializedCache) as ClipboardCache;
            if (cache.devices && cache.deviceHistories) {
              this.sharedCache = cache;
              return true;
            }
          }
        }
        const cache = JSON.parse(proxyValue) as ClipboardCache;
        if (cache.devices && cache.deviceHistories) {
          this.sharedCache = cache;
          return true;
        }
      }
    } catch (error) {
      console.info(`Shared clipboard data proxy read failed: ${JSON.stringify(error)}`);
    }
    return false;
  }

  private async getSharedPreferences(): Promise<preferences.Preferences> {
    if (this.sharedPreferences) {
      return this.sharedPreferences;
    }
    if (!this.storageContext) {
      throw new Error('Shared storage context is unavailable');
    }
    this.sharedPreferences = await preferences.getPreferences(this.storageContext, SHARED_CACHE_PREFERENCES_NAME);
    return this.sharedPreferences;
  }

  private async getSharedDataProxy(): Promise<dataShare.DataProxyHandle> {
    if (this.sharedDataProxy) {
      return this.sharedDataProxy;
    }
    this.sharedDataProxy = await dataShare.createDataProxyHandle();
    return this.sharedDataProxy;
  }

  private async clearLegacyProxyCache(proxy: dataShare.DataProxyHandle): Promise<void> {
    try {
      const manifestResults: Array<dataShare.DataProxyGetResult> = await proxy.get(
        [SHARED_CACHE_PROXY_URI],
        { type: dataShare.DataProxyType.SHARED_CONFIG }
      );
      const manifestValue = manifestResults.length > 0 ? manifestResults[0].value : undefined;
      if (manifestResults.length === 0 || manifestResults[0].result !== dataShare.DataProxyErrorCode.SUCCESS ||
        typeof manifestValue !== 'string' || manifestValue.length === 0) {
        return;
      }
      const manifest: SharedCacheProxyManifest = JSON.parse(manifestValue) as SharedCacheProxyManifest;
      if (manifest.version !== 2 || manifest.chunkCount <= 0) {
        return;
      }
      try {
        await proxy.deleteMyPublishedData(
          { type: dataShare.DataProxyType.SHARED_CONFIG }
        );
        return;
      } catch (error) {
        const legacyUris: Array<string> = [];
        for (let index: number = 0; index < manifest.chunkCount; index++) {
          legacyUris.push(`${SHARED_CACHE_PROXY_LEGACY_CHUNK_PREFIX}${manifest.updatedAt}_${index}`);
        }
        await proxy.delete(
          legacyUris,
          { type: dataShare.DataProxyType.SHARED_CONFIG }
        );
      }
    } catch (error) {
      console.info(`Legacy shared clipboard data proxy cleanup failed: ${JSON.stringify(error)}`);
    }
  }

  private refreshSharedCache(overrideNetworkId: string = '', overrideItems: Array<ClipboardItem> = []): Promise<void> {
    if (!this.primaryProcess || this.sharedCachePath.length === 0 || !this.kvStore || !this.localDevice) {
      return Promise.resolve();
    }
    const refreshTask = (): Promise<void> => this.refreshSharedCacheNow(overrideNetworkId, overrideItems);
    this.cacheRefreshQueue = this.cacheRefreshQueue.then(refreshTask, refreshTask);
    return this.cacheRefreshQueue;
  }

  private async refreshSharedCacheNow(overrideNetworkId: string = '', overrideItems: Array<ClipboardItem> = []): Promise<void> {
    if (!this.primaryProcess || this.sharedCachePath.length === 0 || !this.kvStore || !this.localDevice) {
      return;
    }
    let cacheStage: string = 'start';
    try {
      if (!this.sharedCache) {
        await this.loadSharedCache();
      }
      cacheStage = 'remote sync';
      const remoteDevices: Array<ClipboardDevice> = this.devices.filter(
        (device: ClipboardDevice): boolean => !device.isLocal
      );
      const previousRemoteDevices: Array<ClipboardDevice> = this.sharedCache?.devices.filter(
        (device: ClipboardDevice): boolean => !device.isLocal
      ) ?? [];
      const preservePreviousRemoteCache: boolean = remoteDevices.length === 0 && previousRemoteDevices.length > 0;
      const remoteIds: Array<string> = remoteDevices.map((device: ClipboardDevice): string => device.networkId);
      if (remoteIds.length > 0) {
        try {
          await this.syncDevices(remoteIds, distributedKVStore.SyncMode.PUSH_PULL);
        } catch (error) {
          console.info(`Shared clipboard history sync unavailable: ${JSON.stringify(error)}`);
        }
        await this.waitForSync(500);
      }
      cacheStage = 'local history';
      const localEntries: Array<distributedKVStore.Entry> = await this.kvStore.getEntries(
        this.localDevice.networkId,
        HISTORY_KEY_PREFIX
      );
      const deviceHistories: Array<CachedDeviceHistory> = [];
      cacheStage = 'remote history';
      for (const device of remoteDevices) {
        try {
          let entries: Array<distributedKVStore.Entry> = [];
          for (let attempt: number = 0; attempt < 4; attempt++) {
            if (attempt > 0) {
              await this.waitForSync(500);
            }
            const currentEntries: Array<distributedKVStore.Entry> = await this.kvStore.getEntries(
              device.networkId,
              HISTORY_KEY_PREFIX
            );
            if (currentEntries.length >= entries.length) {
              entries = currentEntries;
            }
          }
          const parsedItems: Array<ClipboardItem> = this.parseEntries(entries, true, device);
          const previousHistory: CachedDeviceHistory | undefined = this.sharedCache?.deviceHistories.find(
            (history: CachedDeviceHistory): boolean => history.networkId === device.networkId
          );
          deviceHistories.push({
            networkId: device.networkId,
            items: parsedItems.length > 0 ? parsedItems : (previousHistory ? previousHistory.items.slice() : [])
          });
        } catch (error) {
          deviceHistories.push({ networkId: device.networkId, items: [] });
        }
      }
      const cache: ClipboardCache = {
        devices: preservePreviousRemoteCache && this.sharedCache ? this.sharedCache.devices.slice() : this.devices.slice(),
        localHistory: this.parseEntries(localEntries, false, this.localDevice),
        deviceHistories: preservePreviousRemoteCache && this.sharedCache
          ? this.sharedCache.deviceHistories.map((history: CachedDeviceHistory): CachedDeviceHistory => {
            return { networkId: history.networkId, items: history.items.slice() };
          })
          : deviceHistories,
        updatedAt: Date.now()
      };
      if (overrideNetworkId.length > 0 && overrideItems.length > 0) {
        const overrideHistory: CachedDeviceHistory | undefined = cache.deviceHistories.find(
          (history: CachedDeviceHistory): boolean => history.networkId === overrideNetworkId
        );
        if (overrideHistory) {
          overrideHistory.items = overrideItems.slice();
        }
      }
      this.sharedCache = cache;
      cacheStage = 'file open';
      const serializedCache: string = JSON.stringify(cache);
      try {
        const file = fileIo.openSync(
          this.sharedCachePath,
          fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC
        );
        cacheStage = 'file write';
        fileIo.writeSync(file.fd, serializedCache);
        cacheStage = 'file close';
        fileIo.closeSync(file);
      } catch (error) {
        console.info(`Shared clipboard cache file write failed at ${cacheStage}, error=${JSON.stringify(error)}`);
      }
      try {
        const preferencesStore: preferences.Preferences = await this.getSharedPreferences();
        await preferencesStore.put(SHARED_CACHE_PREFERENCES_KEY, serializedCache);
        await preferencesStore.flush();
      } catch (error) {
        console.info(`Shared clipboard preferences write failed: ${JSON.stringify(error)}`);
      }
      try {
        const proxy: dataShare.DataProxyHandle = await this.getSharedDataProxy();
        if (this.appIdentifier.length > 0) {
          await this.clearLegacyProxyCache(proxy);
          const manifest: SharedCacheProxyManifest = {
            version: 3,
            updatedAt: cache.updatedAt,
            chunkCount: Math.ceil(serializedCache.length / SHARED_CACHE_PROXY_CHUNK_SIZE)
          };
          const proxyEntries: Array<dataShare.ProxyData> = [];
          for (let index: number = 0; index < manifest.chunkCount; index++) {
            const start: number = index * SHARED_CACHE_PROXY_CHUNK_SIZE;
            proxyEntries.push({
              uri: `${SHARED_CACHE_PROXY_CHUNK_PREFIX}${index}`,
              value: serializedCache.slice(start, start + SHARED_CACHE_PROXY_CHUNK_SIZE),
              allowList: [this.appIdentifier]
            });
          }
          proxyEntries.push({
            uri: SHARED_CACHE_PROXY_URI,
            value: JSON.stringify(manifest),
            allowList: [this.appIdentifier]
          });
          let chunksPublished: boolean = true;
          for (let index: number = 0; index < proxyEntries.length - 1; index++) {
            const chunkPublishResult = await proxy.publish(
              [proxyEntries[index]],
              { type: dataShare.DataProxyType.SHARED_CONFIG }
            );
            if (chunkPublishResult.length === 0 || chunkPublishResult[0].result !== dataShare.DataProxyErrorCode.SUCCESS) {
              chunksPublished = false;
              break;
            }
          }
          if (!chunksPublished) {
            return;
          }
          await proxy.publish(
            [proxyEntries[proxyEntries.length - 1]],
            { type: dataShare.DataProxyType.SHARED_CONFIG }
          );
        }
      } catch (error) {
        console.info(`Shared clipboard data proxy write failed: ${JSON.stringify(error)}`);
      }
    } catch (error) {
      console.info(`Shared clipboard cache write failed at ${cacheStage}, path=${this.sharedCachePath}, error=${JSON.stringify(error)}`);
    }
  }

  private syncDevices(
    networkIds: Array<string>,
    mode: distributedKVStore.SyncMode
  ): Promise<void> {
    const uniqueNetworkIds: Array<string> = networkIds.filter(
      (networkId: string, index: number): boolean => networkId.length > 0 && networkIds.indexOf(networkId) === index
    );
    if (uniqueNetworkIds.length === 0 || !this.kvStore) {
      return Promise.resolve();
    }
    this.syncQueue = this.syncQueue.then(
      (): Promise<void> => this.performSync(uniqueNetworkIds, mode),
      (): Promise<void> => this.performSync(uniqueNetworkIds, mode)
    );
    return this.syncQueue;
  }

  private performSync(
    networkIds: Array<string>,
    mode: distributedKVStore.SyncMode
  ): Promise<void> {
    return new Promise<void>((resolve): void => {
      if (!this.kvStore) {
        resolve();
        return;
      }
      this.syncResolve = resolve;
      try {
        this.kvStore.sync(networkIds, mode, 1000);
      } catch (error) {
        const err = error as BusinessError;
        console.info(`Distributed clipboard sync unavailable. Code: ${err.code}, message: ${err.message}`);
        this.syncResolve = undefined;
        resolve();
        return;
      }
      this.syncTimer = setTimeout((): void => {
        if (this.syncResolve === resolve) {
          this.syncResolve = undefined;
          this.syncTimer = undefined;
          resolve();
        }
      }, 5000);
    });
  }

  private waitForSync(delayMs: number): Promise<void> {
    return new Promise<void>((resolve): void => {
      setTimeout((): void => resolve(), delayMs);
    });
  }

  private async captureLocalPasteboard(): Promise<void> {
    try {
      if (this.systemPasteboard.isRemoteData()) {
        return;
      }
    } catch (error) {
      console.info(`Could not determine pasteboard source: ${JSON.stringify(error)}`);
    }
    const item: ClipboardItem | undefined = await this.readLatest(false);
    if (item) {
      await this.saveLocalClipboard(item.text, '当前设备 · 系统剪贴板');
      this.notifyListeners();
    }
  }

  private async saveLocalClipboard(text: string, source: string): Promise<void> {
    await this.ensureReady();
    const device: ClipboardDevice | undefined = this.localDevice;
    if (!device || !this.kvStore) {
      return;
    }
    const now: number = Date.now();
    const item: ClipboardItem = {
      id: `${now}-${this.sequence++}`,
      text: text,
      source: source,
      remote: false,
      timestamp: now,
      deviceId: device.networkId,
      deviceName: device.deviceName,
      address: device.address
    };
    this.remember(item);
    const stored: StoredClipboardItem = {
      id: item.id,
      text: item.text,
      timestamp: item.timestamp,
      deviceId: item.deviceId,
      deviceName: item.deviceName,
      address: item.address
    };
    await this.kvStore.put(`${HISTORY_KEY_PREFIX}${item.id}`, JSON.stringify(stored));
      void this.syncRemoteDevices();
    if (this.primaryProcess) {
      void this.refreshSharedCache();
    }
  }

  private async publishLocalMeta(): Promise<void> {
    if (!this.kvStore || !this.localDevice) {
      return;
    }
    const meta: StoredDeviceMeta = {
      bundleName: BUNDLE_NAME,
      deviceName: this.localDevice.deviceName,
      address: this.localDevice.address,
      updatedAt: Date.now()
    };
    await this.kvStore.put(DEVICE_META_KEY, JSON.stringify(meta));
  }

  private refreshDevices(): Promise<void> {
    this.devicesRefreshQueue = this.devicesRefreshQueue.then(
      (): Promise<void> => this.refreshDevicesNow(),
      (): Promise<void> => this.refreshDevicesNow()
    );
    return this.devicesRefreshQueue;
  }

  private async refreshDevicesNow(): Promise<void> {
    if (!this.deviceManager || !this.localDevice) {
      return;
    }
    const infos: Array<distributedDeviceManager.DeviceBasicInfo> = this.deviceManager.getAvailableDeviceListSync();
    const result: Array<ClipboardDevice> = [this.localDevice];
    const knownDevices: Array<ClipboardDevice> = this.devices.slice();
    const candidateNetworkIds: Array<string> = infos
      .map((info: distributedDeviceManager.DeviceBasicInfo): string => info.networkId || '')
      .filter((networkId: string): boolean => networkId.length > 0 && networkId !== this.localDevice?.networkId);
    if (this.kvStore && candidateNetworkIds.length > 0) {
      try {
        await this.syncDevices(candidateNetworkIds, distributedKVStore.SyncMode.PUSH_PULL);
      } catch (error) {
        const err = error as BusinessError;
        console.info(`Remote app handshake sync unavailable. Code: ${err.code}, message: ${err.message}`);
      }
    }
    for (const info of infos) {
      const networkId: string | undefined = info.networkId;
      if (!networkId || networkId === this.localDevice.networkId) {
        continue;
      }
      const knownDevice: ClipboardDevice | undefined = knownDevices.find(
        (device: ClipboardDevice): boolean => device.networkId === networkId && !device.isLocal
      );
      let address: string = 'IP未上报 · 系统分布式网络';
      let remoteMeta: StoredDeviceMeta | undefined = undefined;
      if (this.kvStore) {
        try {
          const value: boolean | string | number | Uint8Array = await this.getRemoteValue(networkId, DEVICE_META_KEY);
          if (typeof value === 'string') {
            remoteMeta = JSON.parse(value) as StoredDeviceMeta;
            if (remoteMeta.bundleName && remoteMeta.bundleName !== BUNDLE_NAME) {
              continue;
            }
            if (remoteMeta.address && remoteMeta.address.length > 0) {
              address = remoteMeta.address;
            }
          } else {
            if (knownDevice) {
              result.push(knownDevice);
            }
            continue;
          }
        } catch (error) {
          if (knownDevice) {
            result.push(knownDevice);
          }
          continue;
        }
      } else {
        if (knownDevice) {
          result.push(knownDevice);
        }
        continue;
      }
      result.push({
        networkId: networkId,
        deviceName: info.deviceName || remoteMeta?.deviceName || '未命名设备',
        deviceType: info.deviceType,
        address: address,
        isLocal: false
      });
    }
    this.devices = result;
  }

  private async syncRemoteDevices(): Promise<void> {
    if (!this.kvStore || !this.localDevice) {
      return;
    }
    const networkIds: Array<string> = this.devices
      .filter((device: ClipboardDevice): boolean => !device.isLocal)
      .map((device: ClipboardDevice): string => device.networkId);
    if (networkIds.length === 0) {
      return;
    }
    try {
      await this.syncDevices(networkIds, distributedKVStore.SyncMode.PUSH_PULL);
    } catch (error) {
      const err = error as BusinessError;
      this.lastError = this.formatDistributedError(err);
      console.error(`Failed to sync distributed clipboard. Code: ${err.code}, message: ${err.message}`);
    }
  }

  private getRemoteValue(deviceId: string, key: string): Promise<boolean | string | number | Uint8Array> {
    if (!this.kvStore) {
      return Promise.resolve('');
    }
    return new Promise<boolean | string | number | Uint8Array>((resolve, reject): void => {
      this.kvStore?.get(deviceId, key, (error: BusinessError, value: boolean | string | number | Uint8Array): void => {
        if (error) {
          reject(error);
          return;
        }
        resolve(value);
      });
    });
  }

  private parseEntries(
    entries: Array<distributedKVStore.Entry>,
    remote: boolean,
    device: ClipboardDevice | undefined
  ): Array<ClipboardItem> {
    const result: Array<ClipboardItem> = [];
    entries.forEach((entry: distributedKVStore.Entry): void => {
      if (typeof entry.value.value !== 'string') {
        return;
      }
      try {
        const stored: StoredClipboardItem = JSON.parse(entry.value.value) as StoredClipboardItem;
        result.push({
          id: stored.id || entry.key,
          text: stored.text,
          source: remote ? `${stored.deviceName || (device ? device.deviceName : '其他设备')} · 剪贴板历史` : '当前设备 · 剪贴板历史',
          remote: remote,
          timestamp: stored.timestamp,
          deviceId: stored.deviceId || (device ? device.networkId : ''),
          deviceName: stored.deviceName || (device ? device.deviceName : '其他设备'),
          address: stored.address || (device ? device.address : '')
        });
      } catch (error) {
        console.info(`Ignore malformed clipboard entry: ${entry.key}`);
      }
    });
    result.sort((left: ClipboardItem, right: ClipboardItem): number => right.timestamp - left.timestamp);
    const deduplicated: Array<ClipboardItem> = [];
    result.forEach((item: ClipboardItem): void => {
      const duplicate: ClipboardItem | undefined = deduplicated.find((oldItem: ClipboardItem): boolean => {
        return oldItem.text === item.text
          && oldItem.deviceId === item.deviceId
          && Math.abs(oldItem.timestamp - item.timestamp) <= 2000;
      });
      if (!duplicate) {
        deduplicated.push(item);
      }
    });
    return deduplicated;
  }

  private getLocalAddress(): string {
    try {
      const netHandle: connection.NetHandle = connection.getDefaultNetSync();
      const properties: connection.ConnectionProperties = connection.getConnectionPropertiesSync(netHandle);
      const ipv4: connection.LinkAddress | undefined = properties.linkAddresses.find((item: connection.LinkAddress): boolean => {
        return item.address.family === 1 && item.address.address !== '127.0.0.1';
      });
      return ipv4 ? ipv4.address.address : 'IP未上报 · 系统分布式网络';
    } catch (error) {
      console.info(`Local IP unavailable: ${JSON.stringify(error)}`);
      return 'IP未上报 · 系统分布式网络';
    }
  }

  private remember(item: ClipboardItem): void {
    const existingIndex: number = this.history.findIndex((oldItem: ClipboardItem): boolean => {
      return oldItem.text === item.text && oldItem.deviceId === item.deviceId;
    });
    if (existingIndex >= 0) {
      this.history.splice(existingIndex, 1);
    }
    this.history.unshift(item);
    if (this.history.length > 50) {
      this.history.pop();
    }
  }

  private notifyListeners(): void {
    this.remoteListeners.forEach((listener: ClipboardListener): void => {
      listener();
    });
  }

  private formatDistributedError(error: BusinessError): string {
    if (error.code === 201) {
      return '分布式访问被拒绝，请在系统设置中允许跨设备数据同步';
    }
    if (error.code === 15100004) {
      return '当前设备还没有同步到该设备的剪贴板历史';
    }
    return `分布式剪贴板暂不可用：${error.message}`;
  }
}

export const ClipboardRepository: ClipboardRepositoryImpl = new ClipboardRepositoryImpl();
