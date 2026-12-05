import { describe, it, expect } from '@ohos/hypium';
import { HmacSha1 } from '../../../main/ets/common/utils/HmacSha1';

export default function hmacSha1Test() {
  describe('HmacSha1', () => {
    it('sha1KnownVectors', 0, () => {
      expect(HmacSha1.sha1Hex('abc')).assertEqual('a9993e364706816aba3e25717850c26c9cd0d89d');
      expect(HmacSha1.sha1Hex('The quick brown fox jumps over the lazy dog'))
        .assertEqual('2fd4e1c67a2d28fced849ee1bb76e7391b93eb12');
    });

    it('hmacSha1Rfc2202Case2', 0, () => {
      expect(HmacSha1.hex('Jefe', 'what do ya want for nothing?'))
        .assertEqual('effcdf6ae5eb2fa2d27416d5f184df9c259a7c79');
    });
  });
}
