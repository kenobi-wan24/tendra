// Tests for ../firestore.rules, run against the LOCAL Firestore emulator.
//
// The project id "demo-tendra" is a special emulator-only id: these tests can
// never reach or change the real project tendra-c950f.
//
// Run from this folder:   npm test
// To check the OLD rules for comparison, set RULES_FILE first, for example:
//   set RULES_FILE=..\firestore.rules.old   (Windows cmd)
import { after, before, beforeEach, describe, test } from 'node:test';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import path from 'node:path';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  deleteDoc,
  deleteField,
  doc,
  getDoc,
  serverTimestamp,
  setDoc,
  updateDoc,
} from 'firebase/firestore';

const here = path.dirname(fileURLToPath(import.meta.url));
const rulesFile = process.env.RULES_FILE ?? path.join(here, '..', 'firestore.rules');

const MAYA = 'maya';
const OTHER = 'other-student';

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-tendra',
    firestore: { rules: readFileSync(rulesFile, 'utf8') },
  });
});

after(async () => env?.cleanup());

beforeEach(async () => {
  await env.clearFirestore();
  // Maya already has one exam (written with rules switched off).
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'users/maya/exams/bio'), {
      title: 'Biology Unit Test',
      subject: 'Biology',
      examDate: '2026-12-12',
      notes: '',
      status: 'active',
      createdAt: new Date(),
      updatedAt: new Date(),
    });
  });
});

const db = (uid) => env.authenticatedContext(uid).firestore();
const anon = () => env.unauthenticatedContext().firestore();

/** A topic exactly as the app's TopicFirestoreService.createTopic writes it. */
function newTopic(extra = {}) {
  return {
    name: 'Cell Division',
    note: '',
    estimatedMinutes: 90,
    examId: 'bio',
    completionConfirmed: false,
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
    ...extra,
  };
}

async function seedTopic(data) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'users/maya/exams/bio/topics/t1'), {
      name: 'Cell Division',
      note: '',
      estimatedMinutes: 90,
      examId: 'bio',
      completionConfirmed: false,
      createdAt: new Date(),
      updatedAt: new Date(),
      ...data,
    });
  });
}

const topicPath = 'users/maya/exams/bio/topics/t1';

describe('Topic confidence is optional (DEC-001 M12)', () => {
  test('a topic WITHOUT confidence can be created', async () => {
    await assertSucceeds(setDoc(doc(db(MAYA), topicPath), newTopic()));
  });

  for (const value of ['low', 'medium', 'high']) {
    test(`confidence "${value}" is accepted`, async () => {
      await assertSucceeds(
        setDoc(doc(db(MAYA), topicPath), newTopic({ confidence: value })),
      );
    });
  }

  for (const value of ['Low', 'very high', '', null, 3]) {
    test(`confidence ${JSON.stringify(value)} is rejected`, async () => {
      await assertFails(
        setDoc(doc(db(MAYA), topicPath), newTopic({ confidence: value })),
      );
    });
  }

  test('clearing a rating on edit (field removed) is accepted', async () => {
    await seedTopic({ confidence: 'high' });
    await assertSucceeds(
      updateDoc(doc(db(MAYA), topicPath), {
        name: 'Cell Division',
        note: '',
        estimatedMinutes: 90,
        confidence: deleteField(),
        updatedAt: serverTimestamp(),
      }),
    );
  });

  test('changing a rating to an invalid value on edit is rejected', async () => {
    await seedTopic({ confidence: 'high' });
    await assertFails(
      updateDoc(doc(db(MAYA), topicPath), {
        confidence: 'excellent',
        updatedAt: serverTimestamp(),
      }),
    );
  });
});

describe('Students can only reach their own data', () => {
  test('another student cannot read, create, edit or delete Maya\'s topic', async () => {
    await seedTopic({ confidence: 'low' });
    await assertFails(getDoc(doc(db(OTHER), topicPath)));
    await assertFails(
      setDoc(doc(db(OTHER), 'users/maya/exams/bio/topics/t2'), newTopic()),
    );
    await assertFails(
      updateDoc(doc(db(OTHER), topicPath), { updatedAt: serverTimestamp() }),
    );
    await assertFails(deleteDoc(doc(db(OTHER), topicPath)));
  });

  test('a signed-out visitor cannot read anything', async () => {
    await seedTopic({});
    await assertFails(getDoc(doc(anon(), topicPath)));
    await assertFails(getDoc(doc(anon(), 'users/maya/exams/bio')));
  });

  test('another student cannot read Maya\'s exam or profile', async () => {
    await assertFails(getDoc(doc(db(OTHER), 'users/maya/exams/bio')));
    await assertFails(getDoc(doc(db(OTHER), 'users/maya')));
  });
});

describe('Existing exam and topic CRUD still works', () => {
  test('Maya can create and edit an exam', async () => {
    const exam = doc(db(MAYA), 'users/maya/exams/chem');
    await assertSucceeds(
      setDoc(exam, {
        title: 'Chemistry Quiz',
        subject: 'Chemistry',
        examDate: '2026-12-20',
        notes: '',
        status: 'active',
        createdAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
      }),
    );
    await assertSucceeds(
      updateDoc(exam, { title: 'Chemistry Long Quiz', updatedAt: serverTimestamp() }),
    );
  });

  test('exam delete is still blocked (unchanged)', async () => {
    await assertFails(deleteDoc(doc(db(MAYA), 'users/maya/exams/bio')));
  });

  test('Maya can read, edit and delete her own topic', async () => {
    await seedTopic({ confidence: 'medium' });
    await assertSucceeds(getDoc(doc(db(MAYA), topicPath)));
    await assertSucceeds(
      updateDoc(doc(db(MAYA), topicPath), {
        estimatedMinutes: 120,
        updatedAt: serverTimestamp(),
      }),
    );
    await assertSucceeds(deleteDoc(doc(db(MAYA), topicPath)));
  });
});

describe('Existing restrictions are not weakened', () => {
  test('a topic under an exam that does not exist is rejected', async () => {
    await assertFails(
      setDoc(
        doc(db(MAYA), 'users/maya/exams/missing/topics/t1'),
        newTopic({ examId: 'missing' }),
      ),
    );
  });

  test('a new topic cannot start as already complete', async () => {
    await assertFails(
      setDoc(doc(db(MAYA), topicPath), newTopic({ completionConfirmed: true })),
    );
  });

  test('unknown extra fields are rejected', async () => {
    await assertFails(
      setDoc(doc(db(MAYA), topicPath), newTopic({ mastery: 100 })),
    );
  });

  test('required fields are still required (name)', async () => {
    const topic = newTopic();
    delete topic.name;
    await assertFails(setDoc(doc(db(MAYA), topicPath), topic));
  });

  test('a topic cannot claim a different exam id', async () => {
    await assertFails(
      setDoc(doc(db(MAYA), topicPath), newTopic({ examId: 'chem' })),
    );
  });

  test('estimated minutes must stay within 1–6000', async () => {
    await assertFails(
      setDoc(doc(db(MAYA), topicPath), newTopic({ estimatedMinutes: 0 })),
    );
    await assertFails(
      setDoc(doc(db(MAYA), topicPath), newTopic({ estimatedMinutes: 6001 })),
    );
  });
});
