import abilityTest from './Ability.test';
import hmacSha1Test from './HmacSha1.test';
import cosCredentialStoreTest from './CosCredentialStore.test';
import recordBenchTest from './RecordBench.test';

export default function testsuite() {
  abilityTest();
  hmacSha1Test();
  cosCredentialStoreTest();
  recordBenchTest();
}
