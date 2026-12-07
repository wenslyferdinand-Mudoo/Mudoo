const fs = require('node:fs');
const path = require('node:path');
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');
const {
  collection,
  doc,
  getDoc,
  getDocs,
  query,
  where,
  setDoc,
  updateDoc,
  deleteDoc,
  serverTimestamp,
} = require('firebase/firestore');

const projectId = 'mudoo-rules-test';
let testEnv;

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId,
    firestore: {
      rules: fs.readFileSync(path.join(__dirname, '..', 'firestore.rules'), 'utf8'),
    },
  });
});

beforeEach(async () => {
  await testEnv.clearFirestore();
});

after(async () => {
  await testEnv.cleanup();
});

const profile = (uid) => ({
  uid,
  email: uid + '@example.test',
  username: uid,
  avatar: '',
  createdAt: new Date(),
  updatedAt: serverTimestamp(),
});

const playlist = (id, ownerId, isPublic) => ({
  id,
  name: id,
  description: '',
  ownerId,
  songIds: [],
  isPublic,
  createdAt: new Date(),
  updatedAt: new Date(),
});

describe('Mudoo Firestore ownership rules', () => {
  it('denies unauthenticated access to private profiles', async () => {
    const db = testEnv.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(db, 'users/user-a')));
    await assertFails(setDoc(doc(db, 'users/user-a'), profile('user-a')));
  });

  it('allows an owner to create and read their own profile', async () => {
    const db = testEnv.authenticatedContext('user-a').firestore();
    await assertSucceeds(setDoc(doc(db, 'users/user-a'), profile('user-a')));
    await assertSucceeds(getDoc(doc(db, 'users/user-a')));
  });

  it('denies cross-user profile reads and writes', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'users/user-b'), {
        uid: 'user-b',
        email: 'user-b@example.test',
        username: 'user-b',
        avatar: '',
        createdAt: new Date(),
        updatedAt: new Date(),
      });
    });
    const dbA = testEnv.authenticatedContext('user-a').firestore();
    await assertFails(getDoc(doc(dbA, 'users/user-b')));
    await assertFails(setDoc(doc(dbA, 'users/user-b'), profile('user-b')));
  });

  it('rejects client attempts to set premium or role fields', async () => {
    const db = testEnv.authenticatedContext('user-a').firestore();
    await assertFails(setDoc(doc(db, 'users/user-a'), {
      ...profile('user-a'),
      isPremium: true,
    }));
    await assertFails(setDoc(doc(db, 'users/user-a'), {
      ...profile('user-a'),
      role: 'admin',
    }));
  });

  it('allows safe profile edits without allowing legacy entitlement mutation', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'users/user-a'), {
        ...profile('user-a'),
        isPremium: true,
      });
    });
    const db = testEnv.authenticatedContext('user-a').firestore();
    await assertSucceeds(updateDoc(doc(db, 'users/user-a'), {
      username: 'updated-name',
      updatedAt: serverTimestamp(),
    }));
    await assertFails(updateDoc(doc(db, 'users/user-a'), {
      isPremium: false,
      updatedAt: serverTimestamp(),
    }));
  });

  it('allows owner song metadata and denies another account', async () => {
    const song = {
      id: 'song-1',
      title: 'Local song',
      artist: 'Artist',
      album: '',
      genre: '',
      duration: 180000,
      year: 2024,
      trackNumber: 1,
      playCount: 2,
      isFavorite: false,
      rating: 0,
      lyrics: '',
      tags: [],
      lastPlayed: new Date(),
      syncedAt: new Date(),
    };
    const dbA = testEnv.authenticatedContext('user-a').firestore();
    await assertSucceeds(setDoc(doc(dbA, 'users/user-a/songs/song-1'), song));
    await assertFails(getDoc(doc(dbA, 'users/user-b/songs/song-1')));
    await assertFails(setDoc(doc(dbA, 'users/user-b/songs/song-1'), song));
  });

  it('restricts preferences to their owner and blocks privileged fields', async () => {
    const dbA = testEnv.authenticatedContext('user-a').firestore();
    await assertSucceeds(setDoc(doc(dbA, 'users/user-a/preferences/settings'), {
      theme: 'dark',
      language: 'fr',
    }));
    await assertFails(setDoc(doc(dbA, 'users/user-a/preferences/settings'), {
      isPremium: true,
    }));
    await assertFails(getDoc(doc(dbA, 'users/user-b/preferences/settings')));
  });

  it('preserves legacy privileged preference fields while blocking their mutation', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'users/user-a/preferences/settings'), {
        theme: 'dark',
        language: 'fr',
        isPremium: true,
      });
    });

    const dbA = testEnv.authenticatedContext('user-a').firestore();
    await assertSucceeds(updateDoc(doc(dbA, 'users/user-a/preferences/settings'), {
      theme: 'light',
      updatedAt: serverTimestamp(),
    }));
    await assertFails(updateDoc(doc(dbA, 'users/user-a/preferences/settings'), {
      isPremium: false,
      updatedAt: serverTimestamp(),
    }));
    await assertFails(updateDoc(doc(dbA, 'users/user-a/preferences/settings'), {
      role: 'admin',
      updatedAt: serverTimestamp(),
    }));
  });

  it('allows public playlist reads but only owner mutations', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'playlists/public-1'), playlist('public-1', 'user-b', true));
      await setDoc(doc(ctx.firestore(), 'playlists/private-1'), playlist('private-1', 'user-b', false));
    });
    const dbA = testEnv.authenticatedContext('user-a').firestore();
    await assertSucceeds(getDoc(doc(dbA, 'playlists/public-1')));
    await assertFails(getDoc(doc(dbA, 'playlists/private-1')));
    await assertFails(updateDoc(doc(dbA, 'playlists/public-1'), { name: 'Hijacked' }));
    await assertFails(deleteDoc(doc(dbA, 'playlists/private-1')));
  });

  it('constrains playlist list queries to documents the caller may read', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'playlists/owner-private'), playlist('owner-private', 'user-a', false));
      await setDoc(doc(db, 'playlists/owner-public'), playlist('owner-public', 'user-a', true));
      await setDoc(doc(db, 'playlists/other-public'), playlist('other-public', 'user-b', true));
      await setDoc(doc(db, 'playlists/other-private'), playlist('other-private', 'user-b', false));
    });

    const dbA = testEnv.authenticatedContext('user-a').firestore();
    const ownerQuery = query(collection(dbA, 'playlists'), where('ownerId', '==', 'user-a'));
    const publicQuery = query(collection(dbA, 'playlists'), where('isPublic', '==', true));

    await assertSucceeds(getDocs(ownerQuery));
    await assertSucceeds(getDocs(publicQuery));
    await assertFails(getDocs(collection(dbA, 'playlists')));
  });

  it('allows an owner to create and update their playlist', async () => {
    const db = testEnv.authenticatedContext('user-a').firestore();
    const playlistRef = doc(db, 'playlists/owned-1');
    await assertSucceeds(setDoc(playlistRef, {
      id: 'owned-1',
      name: 'My playlist',
      description: null,
      ownerId: 'user-a',
      songIds: ['song-1'],
      isPublic: false,
      createdAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
    }));
    await assertSucceeds(updateDoc(playlistRef, {
      name: 'Renamed playlist',
      updatedAt: serverTimestamp(),
    }));
    await assertFails(updateDoc(playlistRef, {
      ownerId: 'user-b',
      updatedAt: serverTimestamp(),
    }));
  });

  it('prevents spoofed listening-stat ownership', async () => {
    const dbA = testEnv.authenticatedContext('user-a').firestore();
    await assertFails(setDoc(doc(dbA, 'listening_stats/user-b_2026_12_04'), {
      userId: 'user-b',
      date: new Date(),
      songId: 'song-1',
      playCount: 1,
      totalListeningTime: 1000,
      lastPlayed: new Date(),
    }));
    await assertSucceeds(setDoc(doc(dbA, 'listening_stats/user-a_2026_12_04'), {
      userId: 'user-a',
      date: new Date(),
      songId: 'song-1',
      playCount: 1,
      totalListeningTime: 1000,
      lastPlayed: new Date(),
    }));
    await assertFails(getDoc(doc(dbA, 'listening_stats/user-b_2026_12_04')));
  });

  it('prevents listening-stat ownership changes and negative counters', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'listening_stats/user-a_2026_12_04'), {
        userId: 'user-a',
        date: new Date(),
        songId: 'song-1',
        playCount: 1,
        totalListeningTime: 1000,
        lastPlayed: new Date(),
      });
    });

    const dbA = testEnv.authenticatedContext('user-a').firestore();
    const statsRef = doc(dbA, 'listening_stats/user-a_2026_12_04');

    await assertFails(updateDoc(statsRef, { userId: 'user-b' }));
    await assertFails(updateDoc(statsRef, { playCount: -1 }));
    await assertFails(updateDoc(statsRef, { totalListeningTime: -1 }));
    await assertSucceeds(updateDoc(statsRef, {
      playCount: 2,
      totalListeningTime: 2000,
    }));
  });

  it('rejects malformed or privileged song metadata updates', async () => {
    const dbA = testEnv.authenticatedContext('user-a').firestore();
    const songRef = doc(dbA, 'users/user-a/songs/song-guard-1');
    const validSong = {
      id: 'song-guard-1',
      title: 'Local song',
      artist: 'Artist',
      album: '',
      genre: '',
      duration: 180000,
      year: 2024,
      trackNumber: 1,
      playCount: 0,
      isFavorite: false,
      rating: 0,
      lyrics: '',
      tags: [],
      lastPlayed: new Date(),
      syncedAt: new Date(),
    };

    await assertSucceeds(setDoc(songRef, validSong));
    await assertFails(updateDoc(songRef, { playCount: -1 }));
    await assertFails(updateDoc(songRef, { isFavorite: 'yes' }));
    await assertFails(updateDoc(songRef, { isPremium: true }));
  });

  it('denies unknown collections by default', async () => {
    const db = testEnv.authenticatedContext('user-a').firestore();
    await assertFails(getDoc(doc(db, 'admin_secrets/secret-1')));
    await assertFails(setDoc(doc(db, 'admin_secrets/secret-1'), { secret: 'x' }));
  });
});
