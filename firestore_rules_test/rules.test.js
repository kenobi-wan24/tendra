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
  Timestamp,
  deleteDoc,
  writeBatch,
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

// ---------- Study times (availability, PD-008 and M15) ----------

const weeklyPath = 'users/maya/availability/weekly';
const exceptionPath = `${weeklyPath}/exceptions/2026-12-18`;

/** The usual week exactly as AvailabilityFirestoreService.save writes it. */
function newWeek(days = {}) {
  return {
    days: {
      mon: ['16:00-18:00', '20:00-21:30'],
      tue: [],
      wed: ['16:00-18:00'],
      thu: [],
      fri: ['16:00-18:00'],
      sat: ['09:00-12:00'],
      sun: [],
      ...days,
    },
    updatedAt: serverTimestamp(),
  };
}

function newException(extra = {}) {
  return {
    date: '2026-12-18',
    windows: [],
    updatedAt: serverTimestamp(),
    ...extra,
  };
}

describe('Study times (availability)', () => {
  test('Maya can save and read her week', async () => {
    await assertSucceeds(setDoc(doc(db(MAYA), weeklyPath), newWeek()));
    await assertSucceeds(getDoc(doc(db(MAYA), weeklyPath)));
  });

  test('the week and date changes save together in one batch', async () => {
    // One connection for the batch and both documents: Firestore rejects
    // references from a different instance.
    const maya = db(MAYA);
    const batch = writeBatch(maya);
    batch.set(doc(maya, weeklyPath), newWeek());
    batch.set(doc(maya, exceptionPath), newException());
    await assertSucceeds(batch.commit());
  });

  test('another student cannot read or change Maya\'s study times', async () => {
    await assertFails(getDoc(doc(db(OTHER), weeklyPath)));
    await assertFails(setDoc(doc(db(OTHER), weeklyPath), newWeek()));
    await assertFails(setDoc(doc(db(OTHER), exceptionPath), newException()));
  });

  test('only the document called "weekly" is allowed', async () => {
    await assertFails(setDoc(doc(db(MAYA), 'users/maya/availability/other'), newWeek()));
  });

  test('a missing day, an extra field or a broken time is rejected', async () => {
    const missingDay = newWeek();
    delete missingDay.days.sun;
    await assertFails(setDoc(doc(db(MAYA), weeklyPath), missingDay));
    await assertFails(
      setDoc(doc(db(MAYA), weeklyPath), { ...newWeek(), dailyCap: 60 }),
    );
    await assertFails(
      setDoc(doc(db(MAYA), weeklyPath), newWeek({ mon: ['4pm-6pm'] })),
    );
    await assertFails(
      setDoc(doc(db(MAYA), weeklyPath), newWeek({ mon: ['25:00-26:00'] })),
    );
  });

  test('more than four study times in a day is rejected', async () => {
    const five = ['06:00-07:00', '08:00-09:00', '10:00-11:00', '12:00-13:00', '14:00-15:00'];
    await assertFails(setDoc(doc(db(MAYA), weeklyPath), newWeek({ mon: five })));
  });

  test('a date change must match its document id', async () => {
    await assertSucceeds(setDoc(doc(db(MAYA), exceptionPath), newException()));
    await assertFails(
      setDoc(doc(db(MAYA), exceptionPath), newException({ date: '2026-12-19' })),
    );
  });

  test('a date change with different hours is accepted, and can be removed', async () => {
    await assertSucceeds(
      setDoc(doc(db(MAYA), exceptionPath), newException({ windows: ['09:00-11:00'] })),
    );
    await assertSucceeds(deleteDoc(doc(db(MAYA), exceptionPath)));
  });

  test('the usual week cannot be deleted', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), weeklyPath), { ...newWeek(), updatedAt: new Date() });
    });
    await assertFails(deleteDoc(doc(db(MAYA), weeklyPath)));
  });
});

// ---------- Study sessions and plans (M17, M18, M20) ----------

const sessionPath = 'users/maya/sessions/s1';

/** A session exactly as SessionFirestoreService.savePlan writes it. */
function newSession(extra = {}) {
  return {
    examId: 'bio',
    topicId: 't1',
    plannedStart: Timestamp.fromDate(new Date('2026-12-08T08:00:00Z')),
    plannedMinutes: 30,
    status: 'planned',
    planId: 'p1',
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
    ...extra,
  };
}

function newPlan(extra = {}) {
  return {
    scope: 'all',
    sessionCount: 1,
    plannedMinutes: 30,
    createdAt: serverTimestamp(),
    ...extra,
  };
}

async function seedSession(data) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), sessionPath), {
      ...newSession(),
      createdAt: new Date(),
      updatedAt: new Date(),
      ...data,
    });
  });
}

describe('Study sessions and plans', () => {
  test('a plan, its sessions and a replaced session save in one batch', async () => {
    await seedSession({});
    const maya = db(MAYA);
    const batch = writeBatch(maya);
    batch.set(doc(maya, 'users/maya/plans/p2'), newPlan());
    batch.set(doc(maya, 'users/maya/sessions/s2'), newSession({ planId: 'p2' }));
    batch.update(doc(maya, sessionPath), {
      status: 'superseded',
      supersededByPlanId: 'p2',
      updatedAt: serverTimestamp(),
    });
    await assertSucceeds(batch.commit());
  });

  test('another student cannot read or create Maya\'s sessions or plans', async () => {
    await seedSession({});
    await assertFails(getDoc(doc(db(OTHER), sessionPath)));
    await assertFails(setDoc(doc(db(OTHER), 'users/maya/sessions/s2'), newSession()));
    await assertFails(setDoc(doc(db(OTHER), 'users/maya/plans/p2'), newPlan()));
  });

  test('a new session must start as planned', async () => {
    await assertFails(
      setDoc(doc(db(MAYA), sessionPath), newSession({ status: 'completed' })),
    );
  });

  test('session length must stay within 15-90 minutes (M18)', async () => {
    await assertFails(setDoc(doc(db(MAYA), sessionPath), newSession({ plannedMinutes: 10 })));
    await assertFails(setDoc(doc(db(MAYA), sessionPath), newSession({ plannedMinutes: 120 })));
    await assertSucceeds(setDoc(doc(db(MAYA), sessionPath), newSession({ plannedMinutes: 15 })));
  });

  test('sessions are never deleted (M20)', async () => {
    await seedSession({});
    await assertFails(deleteDoc(doc(db(MAYA), sessionPath)));
  });

  test('only a planned session can be superseded, and nothing else changes', async () => {
    await seedSession({ status: 'completed' });
    await assertFails(
      updateDoc(doc(db(MAYA), sessionPath), {
        status: 'superseded',
        supersededByPlanId: 'p2',
        updatedAt: serverTimestamp(),
      }),
    );
    await seedSession({ status: 'planned' });
    await assertFails(
      updateDoc(doc(db(MAYA), sessionPath), {
        status: 'superseded',
        supersededByPlanId: 'p2',
        plannedMinutes: 60,
        updatedAt: serverTimestamp(),
      }),
    );
  });

  test('a saved plan record cannot be changed or deleted', async () => {
    await assertSucceeds(setDoc(doc(db(MAYA), 'users/maya/plans/p1'), newPlan()));
    await assertFails(updateDoc(doc(db(MAYA), 'users/maya/plans/p1'), { sessionCount: 9 }));
    await assertFails(deleteDoc(doc(db(MAYA), 'users/maya/plans/p1')));
  });
});

// ---------- Focus timer transitions (M8, M20) and preferences (M21) ----------

describe('Focus timer', () => {
  const now = () => Timestamp.fromDate(new Date('2026-12-08T08:05:00Z'));

  test('a planned session can be started', async () => {
    await seedSession({ status: 'planned' });
    await assertSucceeds(
      updateDoc(doc(db(MAYA), sessionPath), {
        status: 'in_progress',
        startedAt: now(),
        pausedSeconds: 0,
        updatedAt: serverTimestamp(),
      }),
    );
  });

  test('a running session can be paused and resumed', async () => {
    await seedSession({ status: 'in_progress', startedAt: new Date(), pausedSeconds: 0 });
    await assertSucceeds(
      updateDoc(doc(db(MAYA), sessionPath), { pausedAt: now(), updatedAt: serverTimestamp() }),
    );
    await assertSucceeds(
      updateDoc(doc(db(MAYA), sessionPath), {
        pausedAt: deleteField(),
        pausedSeconds: 90,
        updatedAt: serverTimestamp(),
      }),
    );
  });

  test('a running session can be finished or ended early with focused minutes', async () => {
    await seedSession({ status: 'in_progress', startedAt: new Date(), pausedSeconds: 0 });
    await assertSucceeds(
      updateDoc(doc(db(MAYA), sessionPath), {
        status: 'partial',
        focusedMinutes: 12,
        endedAt: now(),
        updatedAt: serverTimestamp(),
      }),
    );
  });

  test('an interrupted session keeps its interruption when confirmed (O-1)', async () => {
    await seedSession({ status: 'in_progress', startedAt: new Date(), pausedSeconds: 0 });
    await assertSucceeds(
      updateDoc(doc(db(MAYA), sessionPath), {
        status: 'interrupted',
        interruptedAt: now(),
        updatedAt: serverTimestamp(),
      }),
    );
    await assertSucceeds(
      updateDoc(doc(db(MAYA), sessionPath), {
        status: 'completed',
        focusedMinutes: 30,
        endedAt: now(),
        updatedAt: serverTimestamp(),
      }),
    );
    // Removing the interruption record is not allowed.
    await seedSession({ status: 'interrupted', interruptedAt: new Date() });
    await assertFails(
      updateDoc(doc(db(MAYA), sessionPath), {
        status: 'completed',
        focusedMinutes: 30,
        endedAt: now(),
        interruptedAt: deleteField(),
        updatedAt: serverTimestamp(),
      }),
    );
  });

  test('a completed session can never change again (PD-005)', async () => {
    await seedSession({ status: 'completed', focusedMinutes: 30, endedAt: new Date() });
    await assertFails(
      updateDoc(doc(db(MAYA), sessionPath), { focusedMinutes: 90, updatedAt: serverTimestamp() }),
    );
    await assertFails(
      updateDoc(doc(db(MAYA), sessionPath), {
        status: 'in_progress',
        startedAt: now(),
        pausedSeconds: 0,
        updatedAt: serverTimestamp(),
      }),
    );
  });

  test('a session cannot skip from planned straight to completed', async () => {
    await seedSession({ status: 'planned' });
    await assertFails(
      updateDoc(doc(db(MAYA), sessionPath), {
        status: 'completed',
        focusedMinutes: 30,
        endedAt: now(),
        updatedAt: serverTimestamp(),
      }),
    );
  });

  test('focused minutes must be a sensible whole number', async () => {
    await seedSession({ status: 'in_progress', startedAt: new Date(), pausedSeconds: 0 });
    await assertFails(
      updateDoc(doc(db(MAYA), sessionPath), {
        status: 'completed',
        focusedMinutes: -5,
        endedAt: now(),
        updatedAt: serverTimestamp(),
      }),
    );
  });

  test('another student cannot start Maya\'s session', async () => {
    await seedSession({ status: 'planned' });
    await assertFails(
      updateDoc(doc(db(OTHER), sessionPath), {
        status: 'in_progress',
        startedAt: now(),
        pausedSeconds: 0,
        updatedAt: serverTimestamp(),
      }),
    );
  });
});

describe('Passed sessions (missed sessions, M16)', () => {
  const now = () => Timestamp.fromDate(new Date('2026-12-08T09:00:00Z'));
  const confirm = (status, focusedMinutes) => ({
    status,
    focusedMinutes,
    confirmedAt: now(),
    updatedAt: serverTimestamp(),
  });

  // seedSession plans 8 Dec 2026, 08:00 UTC: its time has passed.
  test('a passed session can be confirmed missed, partly done or done', async () => {
    for (const [status, minutes] of [['missed', 0], ['partial', 10], ['completed', 30]]) {
      await seedSession({ status: 'planned' });
      await assertSucceeds(updateDoc(doc(db(MAYA), sessionPath), confirm(status, minutes)));
    }
  });

  test('missed credits no minutes; done and partly done need some', async () => {
    await seedSession({ status: 'planned' });
    await assertFails(updateDoc(doc(db(MAYA), sessionPath), confirm('missed', 5)));
    await assertFails(updateDoc(doc(db(MAYA), sessionPath), confirm('completed', 0)));
    await assertFails(updateDoc(doc(db(MAYA), sessionPath), confirm('partial', 601)));
  });

  test('a session whose time has not passed cannot be confirmed', async () => {
    await seedSession({
      status: 'planned',
      plannedStart: new Date('2099-01-01T08:00:00Z'),
    });
    await assertFails(updateDoc(doc(db(MAYA), sessionPath), confirm('missed', 0)));
  });

  test('a confirmed session is not confirmed again', async () => {
    await seedSession({ status: 'missed', focusedMinutes: 0, confirmedAt: new Date() });
    await assertFails(updateDoc(doc(db(MAYA), sessionPath), confirm('completed', 30)));
  });

  test('confirming cannot change the plan or other fields', async () => {
    await seedSession({ status: 'planned' });
    await assertFails(
      updateDoc(doc(db(MAYA), sessionPath), { ...confirm('missed', 0), topicId: 't2' }),
    );
  });

  test('another student cannot confirm Maya\'s session', async () => {
    await seedSession({ status: 'planned' });
    await assertFails(updateDoc(doc(db(OTHER), sessionPath), confirm('missed', 0)));
  });
});

const recoveryPath = 'users/maya/recoveries/r1';

/** A proposal exactly as RecoveryFirestoreService.createProposal writes it. */
function newRecovery(extra = {}) {
  return {
    status: 'pending',
    items: [{
      examId: 'bio',
      topicId: 't1',
      sourceSessionIds: ['s1'],
      start: Timestamp.fromDate(new Date('2026-12-10T08:00:00Z')),
      plannedMinutes: 30,
      unfinishedMinutes: 30,
      changed: false,
    }],
    unfit: [],
    sourceSessionIds: ['s1'],
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
    ...extra,
  };
}

async function seedRecovery(data) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), recoveryPath), {
      ...newRecovery(),
      createdAt: new Date(),
      updatedAt: new Date(),
      ...data,
    });
  });
}

const decided = (status, extra = {}) => ({
  status,
  decidedAt: serverTimestamp(),
  updatedAt: serverTimestamp(),
  ...extra,
});

describe('Recovery proposals (M19, M24)', () => {
  test('a pending proposal can be stored, and a stale one replaced in the same batch', async () => {
    const maya = db(MAYA);
    await assertSucceeds(setDoc(doc(maya, recoveryPath), newRecovery()));
    const batch = writeBatch(maya);
    batch.set(doc(maya, 'users/maya/recoveries/r2'),
      newRecovery({ replacesRecoveryId: 'r1', changeReason: 'timesChanged' }));
    batch.update(doc(maya, recoveryPath), decided('superseded', { replacedByRecoveryId: 'r2' }));
    await assertSucceeds(batch.commit());
  });

  test('a new proposal must start as pending, with known fields only', async () => {
    const maya = db(MAYA);
    await assertFails(setDoc(doc(maya, recoveryPath), newRecovery({ status: 'accepted' })));
    await assertFails(setDoc(doc(maya, recoveryPath), newRecovery({ extra: 1 })));
    await assertFails(setDoc(doc(maya, recoveryPath), newRecovery({ changeReason: 'because' })));
    await assertFails(setDoc(doc(maya, recoveryPath), newRecovery({ sourceSessionIds: [] })));
  });

  test('accept: new sessions linked to the proposal save in one batch with it', async () => {
    await seedRecovery({});
    const maya = db(MAYA);
    const ok = writeBatch(maya);
    const { planId, ...withoutPlan } = newSession();
    ok.set(doc(maya, 'users/maya/sessions/n1'), {
      ...withoutPlan,
      recoveryId: 'r1',
      recoveredFromSessionIds: ['s1'],
    });
    ok.update(doc(maya, recoveryPath), decided('accepted'));
    await assertSucceeds(ok.commit());
  });

  test('a recovered session needs its links, and cannot also claim a plan', async () => {
    const maya = db(MAYA);
    const { planId, ...withoutPlan } = newSession();
    await assertFails(setDoc(doc(maya, 'users/maya/sessions/n1'),
      { ...withoutPlan, recoveryId: 'r1', recoveredFromSessionIds: [] }));
    await assertFails(setDoc(doc(maya, 'users/maya/sessions/n1'),
      newSession({ recoveryId: 'r1', recoveredFromSessionIds: ['s1'] })));
  });

  test('accepting as proposed cannot change the items; modified can', async () => {
    await seedRecovery({});
    const maya = db(MAYA);
    const moved = newRecovery().items.map((i) => ({ ...i, changed: true }));
    await assertFails(updateDoc(doc(maya, recoveryPath), decided('accepted', { items: moved })));
    await assertSucceeds(updateDoc(doc(maya, recoveryPath), decided('modified', { items: moved })));
  });

  test('reject changes only the status', async () => {
    await seedRecovery({});
    const maya = db(MAYA);
    await assertFails(updateDoc(doc(maya, recoveryPath), decided('rejected', { items: [] })));
    await assertSucceeds(updateDoc(doc(maya, recoveryPath), decided('rejected')));
  });

  test('a new plan can supersede a pending proposal (O-3)', async () => {
    await seedRecovery({});
    await assertSucceeds(updateDoc(doc(db(MAYA), recoveryPath),
      decided('superseded', { supersededByPlanId: 'p2' })));
  });

  test('a decided proposal never changes again, and nothing is deleted', async () => {
    await seedRecovery({ status: 'rejected', decidedAt: new Date() });
    const maya = db(MAYA);
    await assertFails(updateDoc(doc(maya, recoveryPath), decided('accepted')));
    await assertFails(deleteDoc(doc(maya, recoveryPath)));
  });

  test('decidedAt must be the server time', async () => {
    await seedRecovery({});
    await assertFails(updateDoc(doc(db(MAYA), recoveryPath), {
      status: 'rejected',
      decidedAt: new Date(),
      updatedAt: serverTimestamp(),
    }));
  });

  test('another student cannot read or change Maya\'s proposals', async () => {
    await seedRecovery({});
    const other = db(OTHER);
    await assertFails(getDoc(doc(other, recoveryPath)));
    await assertFails(updateDoc(doc(other, recoveryPath), decided('rejected')));
  });
});

describe('Preferences', () => {
  const prefsPath = 'users/maya/settings/preferences';

  test('Maya can choose her timer mode', async () => {
    await assertSucceeds(
      setDoc(doc(db(MAYA), prefsPath), { timerMode: 'continue', updatedAt: serverTimestamp() }),
    );
    await assertSucceeds(getDoc(doc(db(MAYA), prefsPath)));
  });

  test('only known timer modes and fields are accepted', async () => {
    await assertFails(
      setDoc(doc(db(MAYA), prefsPath), { timerMode: 'forever', updatedAt: serverTimestamp() }),
    );
    await assertFails(
      setDoc(doc(db(MAYA), prefsPath), {
        timerMode: 'stop',
        theme: 'dark',
        updatedAt: serverTimestamp(),
      }),
    );
  });

  test('another student cannot read or change it', async () => {
    await assertFails(getDoc(doc(db(OTHER), prefsPath)));
    await assertFails(
      setDoc(doc(db(OTHER), prefsPath), { timerMode: 'stop', updatedAt: serverTimestamp() }),
    );
  });
});
