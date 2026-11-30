import { supabase } from '../config/supabase.js';

export async function getAllRequests() {
  const { data, error } = await supabase
    .from('access_requests')
    .select('*')
    .order('created_at', { ascending: false });
  if (error) throw error;
  return data || [];
}

export async function findPendingByEmail(email) {
  const { data, error } = await supabase
    .from('access_requests')
    .select('*')
    .eq('official_email', String(email).trim().toLowerCase())
    .eq('status', 'pending')
    .limit(1)
    .maybeSingle();
  if (error) throw error;
  return data;
}

export async function createRequest({ fullName, officialEmail, badgeNumber, department, designation, jurisdiction, requestedRole, reason }) {
  const { data, error } = await supabase
    .from('access_requests')
    .insert({
      full_name: fullName,
      official_email: String(officialEmail).trim().toLowerCase(),
      badge_number: badgeNumber || null,
      department,
      designation,
      jurisdiction,
      requested_role: requestedRole,
      reason,
      status: 'pending',
    })
    .select('*')
    .single();
  if (error) throw error;
  return data;
}

export async function updateRequest(id, updates) {
  const { data, error } = await supabase
    .from('access_requests')
    .update({ ...updates, updated_at: new Date().toISOString() })
    .eq('id', id)
    .select('*')
    .maybeSingle();
  if (error) throw error;
  return data;
}
