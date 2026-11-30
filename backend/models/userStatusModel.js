import { supabase } from '../config/supabase.js';

// The database profile is the source of truth. Serverless instances do not
// share a writable filesystem, so account state must never live in local JSON.
export function getUserStatus(_userId, profileStatus = 'active') {
  return profileStatus || 'active';
}

export async function setUserStatus(userId, status, email = null) {
  const update = { status };
  if (email) update.email = String(email).trim().toLowerCase();
  const { data, error } = await supabase
    .from('profiles')
    .update(update)
    .eq('id', userId)
    .select('id,status')
    .maybeSingle();
  if (error) throw error;
  if (!data) throw new Error('The account profile was not found while updating its status.');
  return data.status;
}
