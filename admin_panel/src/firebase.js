import { initializeApp } from 'firebase/app';
import { getAuth } from 'firebase/auth';
import { getFirestore } from 'firebase/firestore';

export const firebaseConfig = {
  apiKey: 'AIzaSyBxI4vA2s_7MavFPCN3sEpYji9NVW15p1M',
  authDomain: 'firebaseapp.com',
  projectId: 'aquapure-16fa3',
  storageBucket: 'aquapure-16fa3.firebasestorage.app',
  messagingSenderId: '662385007849',
  appId: '1:662385007849:web:16c5f3a18ebb1908416478',
};

const app = initializeApp(firebaseConfig);
export const db = getFirestore(app);
export const auth = getAuth(app);
