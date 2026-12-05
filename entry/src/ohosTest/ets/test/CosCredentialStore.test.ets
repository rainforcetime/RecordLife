import { describe, it, expect } from '@ohos/hypium';
import { CosCredentialStore, CosCredentials } from '../../../main/ets/service/CosCredentialStore';

export default function cosCredentialStoreTest() {
  describe('CosCredentialStore', () => {
    it('saveLoadClear', 0, async () => {
      const original: CosCredentials | null = await CosCredentialStore.load();
      try {
        const saved = await CosCredentialStore.save('ohos-test-id', 'ohos-test-key');
        expect(saved).assertTrue();

        const loaded = await CosCredentialStore.load();
        expect(loaded !== null).assertTrue();
        if (loaded !== null) {
          expect(loaded.secretId).assertEqual('ohos-test-id');
          expect(loaded.secretKey).assertEqual('ohos-test-key');
        }

        await CosCredentialStore.clear();
        const cleared = await CosCredentialStore.load();
        expect(cleared === null).assertTrue();
      } finally {
        if (original !== null) {
          await CosCredentialStore.save(original.secretId, original.secretKey);
        } else {
          await CosCredentialStore.clear();
        }
      }
    });
  });
}
