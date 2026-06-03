-- =============================================================
-- CLINIQUE CHAT - Complete Setup (run ONCE in SQL Editor)
-- =============================================================
-- بعد التشغيل، سجل الدخول بـ:
--   admin@clinique.com / password123
--   doctor@clinique.com / password123
--   nurse@clinique.com / password123
--   patient@clinique.com / password123
-- =============================================================

-- EXTENSIONS
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- AUTO-UPDATE FUNCTION
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN NEW.updated_at = NOW(); RETURN NEW; END;
$$ language 'plpgsql';

-- =========== MISSING TABLES ===========

CREATE TABLE IF NOT EXISTS groups (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  description TEXT,
  created_by UUID NOT NULL REFERENCES profiles(id),
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS group_members (
  group_id UUID NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  role TEXT NOT NULL DEFAULT 'member' CHECK (role IN ('admin', 'member')),
  joined_at TIMESTAMPTZ DEFAULT NOW(),
  PRIMARY KEY (group_id, user_id)
);

CREATE TABLE IF NOT EXISTS tasks (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  title TEXT NOT NULL,
  description TEXT,
  urgent BOOLEAN DEFAULT false,
  created_by UUID NOT NULL REFERENCES profiles(id),
  assigned_to UUID REFERENCES profiles(id),
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','in_progress','completed','cancelled')),
  due_date DATE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS notifications (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  body TEXT,
  type TEXT NOT NULL DEFAULT 'message' CHECK (type IN ('message','appointment','task','system')),
  ref_id UUID,
  read BOOLEAN DEFAULT false,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS device_tokens (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  token TEXT NOT NULL,
  platform TEXT NOT NULL CHECK (platform IN ('android', 'ios', 'web')),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- =========== ADD MISSING COLUMNS TO EXISTING TABLES ===========

-- Profiles
ALTER TABLE profiles ADD COLUMN IF NOT EXISTS avatar_url TEXT;
ALTER TABLE profiles ADD COLUMN IF NOT EXISTS public_key TEXT;
ALTER TABLE profiles ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT NOW();

-- Appointments
ALTER TABLE appointments ADD COLUMN IF NOT EXISTS title TEXT NOT NULL DEFAULT 'Consultation';
ALTER TABLE appointments ADD COLUMN IF NOT EXISTS specialty TEXT;
ALTER TABLE appointments ADD COLUMN IF NOT EXISTS notes TEXT;
ALTER TABLE appointments ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT NOW();

-- Messages - drop old check if exists, add columns, then re-add check
ALTER TABLE messages DROP CONSTRAINT IF EXISTS messages_check;

ALTER TABLE messages ADD COLUMN IF NOT EXISTS group_id UUID REFERENCES groups(id) ON DELETE CASCADE;
ALTER TABLE messages ADD COLUMN IF NOT EXISTS encrypted BOOLEAN DEFAULT false;
ALTER TABLE messages ADD COLUMN IF NOT EXISTS file_url TEXT;
ALTER TABLE messages ADD COLUMN IF NOT EXISTS file_type TEXT;
ALTER TABLE messages ADD COLUMN IF NOT EXISTS file_name TEXT;
ALTER TABLE messages ADD COLUMN IF NOT EXISTS file_size BIGINT;
ALTER TABLE messages ADD COLUMN IF NOT EXISTS voice_url TEXT;
ALTER TABLE messages ADD COLUMN IF NOT EXISTS voice_duration NUMERIC;
ALTER TABLE messages ADD COLUMN IF NOT EXISTS mentions TEXT[] DEFAULT '{}';
ALTER TABLE messages ADD COLUMN IF NOT EXISTS type TEXT NOT NULL DEFAULT 'text' CHECK (type IN ('text','image','video','file','voice'));
ALTER TABLE messages ADD COLUMN IF NOT EXISTS reply_to UUID REFERENCES messages(id);
ALTER TABLE messages ADD COLUMN IF NOT EXISTS forwarded_from UUID REFERENCES messages(id);
ALTER TABLE messages ADD COLUMN IF NOT EXISTS read_at TIMESTAMPTZ;

ALTER TABLE messages ADD CONSTRAINT messages_check CHECK (
  (receiver_id IS NOT NULL AND group_id IS NULL) OR
  (receiver_id IS NULL AND group_id IS NOT NULL)
);

-- =========== INDEXES ===========

CREATE INDEX IF NOT EXISTS idx_profiles_role ON profiles(role);
CREATE INDEX IF NOT EXISTS idx_group_members_user ON group_members(user_id);
CREATE INDEX IF NOT EXISTS idx_messages_receiver ON messages(receiver_id);
CREATE INDEX IF NOT EXISTS idx_messages_group ON messages(group_id);
CREATE INDEX IF NOT EXISTS idx_messages_sender ON messages(sender_id);
CREATE INDEX IF NOT EXISTS idx_messages_created ON messages(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_messages_type ON messages(type);
CREATE INDEX IF NOT EXISTS idx_appointments_date ON appointments(appointment_date);
CREATE INDEX IF NOT EXISTS idx_appointments_patient ON appointments(patient_id);
CREATE INDEX IF NOT EXISTS idx_appointments_doctor ON appointments(doctor_id);
CREATE INDEX IF NOT EXISTS idx_tasks_urgent ON tasks(urgent) WHERE urgent = true;
CREATE INDEX IF NOT EXISTS idx_tasks_assigned ON tasks(assigned_to);
CREATE INDEX IF NOT EXISTS idx_notifications_user ON notifications(user_id, read);
CREATE INDEX IF NOT EXISTS idx_notifications_created ON notifications(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_device_tokens_user ON device_tokens(user_id);
CREATE INDEX IF NOT EXISTS idx_messages_search ON messages USING GIN(to_tsvector('english', content));

-- =========== ROW LEVEL SECURITY ===========

-- Enable RLS on new tables
ALTER TABLE groups ENABLE ROW LEVEL SECURITY;
ALTER TABLE group_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE device_tokens ENABLE ROW LEVEL SECURITY;

-- Enable RLS on existing tables (safe to run again)
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE appointments ENABLE ROW LEVEL SECURITY;
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;

-- Profiles policies
DROP POLICY IF EXISTS "Anyone can view profiles" ON profiles;
DROP POLICY IF EXISTS "Users can insert own profile" ON profiles;
DROP POLICY IF EXISTS "Users can update own profile" ON profiles;
DROP POLICY IF EXISTS "Admins can update any profile" ON profiles;
CREATE POLICY "Anyone can view profiles" ON profiles FOR SELECT USING (true);
CREATE POLICY "Users can insert own profile" ON profiles FOR INSERT WITH CHECK (auth.uid() = id);
CREATE POLICY "Users can update own profile" ON profiles FOR UPDATE USING (auth.uid() = id);
CREATE POLICY "Admins can update any profile" ON profiles FOR UPDATE
  USING (auth.uid() IN (SELECT id FROM profiles WHERE role = 'admin'));

-- Groups policies
DROP POLICY IF EXISTS "Members can view groups" ON groups;
DROP POLICY IF EXISTS "Admins can create groups" ON groups;
DROP POLICY IF EXISTS "Admins can update groups" ON groups;
CREATE POLICY "Members can view groups" ON groups FOR SELECT
  USING (EXISTS (SELECT 1 FROM group_members WHERE group_id = groups.id AND user_id = auth.uid()));
CREATE POLICY "Admins can create groups" ON groups FOR INSERT
  WITH CHECK (auth.uid() = created_by);
CREATE POLICY "Admins can update groups" ON groups FOR UPDATE
  USING (auth.uid() = created_by);

-- Group members policies
DROP POLICY IF EXISTS "Members can view members" ON group_members;
DROP POLICY IF EXISTS "Admins can manage members" ON group_members;
DROP POLICY IF EXISTS "Admins can remove members" ON group_members;
CREATE POLICY "Members can view members" ON group_members FOR SELECT
  USING (EXISTS (SELECT 1 FROM group_members gm WHERE gm.group_id = group_members.group_id AND gm.user_id = auth.uid()));
CREATE POLICY "Admins can manage members" ON group_members FOR INSERT
  WITH CHECK (EXISTS (SELECT 1 FROM group_members gm WHERE gm.group_id = group_members.group_id AND gm.user_id = auth.uid() AND gm.role = 'admin'));
CREATE POLICY "Admins can remove members" ON group_members FOR DELETE
  USING (EXISTS (SELECT 1 FROM group_members gm WHERE gm.group_id = group_members.group_id AND gm.user_id = auth.uid() AND gm.role = 'admin'));

-- Messages policies
DROP POLICY IF EXISTS "Users can view their messages" ON messages;
DROP POLICY IF EXISTS "Users can send messages" ON messages;
CREATE POLICY "Users can view their messages" ON messages FOR SELECT
  USING (
    auth.uid() = sender_id OR
    auth.uid() = receiver_id OR
    (group_id IS NOT NULL AND EXISTS (
      SELECT 1 FROM group_members WHERE group_id = messages.group_id AND user_id = auth.uid()
    ))
  );
CREATE POLICY "Users can send messages" ON messages FOR INSERT
  WITH CHECK (
    auth.uid() = sender_id AND (
      receiver_id IS NOT NULL OR
      (group_id IS NOT NULL AND EXISTS (
        SELECT 1 FROM group_members WHERE group_id = messages.group_id AND user_id = auth.uid()
      ))
    )
  );

-- Appointments policies
DROP POLICY IF EXISTS "Participants can view appointments" ON appointments;
DROP POLICY IF EXISTS "Staff can create appointments" ON appointments;
DROP POLICY IF EXISTS "Participants can update appointments" ON appointments;
CREATE POLICY "Participants can view appointments" ON appointments FOR SELECT
  USING (auth.uid() = patient_id OR auth.uid() = doctor_id);
CREATE POLICY "Staff can create appointments" ON appointments FOR INSERT
  WITH CHECK (auth.uid() = patient_id OR auth.uid() = doctor_id);
CREATE POLICY "Participants can update appointments" ON appointments FOR UPDATE
  USING (auth.uid() = patient_id OR auth.uid() = doctor_id);

-- Tasks policies
DROP POLICY IF EXISTS "Users can view tasks" ON tasks;
DROP POLICY IF EXISTS "Users can create tasks" ON tasks;
DROP POLICY IF EXISTS "Users can update tasks" ON tasks;
CREATE POLICY "Users can view tasks" ON tasks FOR SELECT
  USING (auth.uid() = created_by OR auth.uid() = assigned_to OR EXISTS (
    SELECT 1 FROM profiles WHERE id = auth.uid() AND role IN ('admin', 'doctor')
  ));
CREATE POLICY "Users can create tasks" ON tasks FOR INSERT
  WITH CHECK (auth.uid() = created_by);
CREATE POLICY "Users can update tasks" ON tasks FOR UPDATE
  USING (auth.uid() = created_by OR auth.uid() = assigned_to);

-- Notifications policies
DROP POLICY IF EXISTS "Users can view own notifications" ON notifications;
DROP POLICY IF EXISTS "System can create notifications" ON notifications;
DROP POLICY IF EXISTS "Users can mark read" ON notifications;
CREATE POLICY "Users can view own notifications" ON notifications FOR SELECT
  USING (auth.uid() = user_id);
CREATE POLICY "System can create notifications" ON notifications FOR INSERT
  WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can mark read" ON notifications FOR UPDATE
  USING (auth.uid() = user_id);

-- Device tokens policies
DROP POLICY IF EXISTS "Users can view own tokens" ON device_tokens;
DROP POLICY IF EXISTS "Users can insert own tokens" ON device_tokens;
DROP POLICY IF EXISTS "Users can delete own tokens" ON device_tokens;
DROP POLICY IF EXISTS "Users can update own tokens" ON device_tokens;
CREATE POLICY "Users can view own tokens" ON device_tokens FOR SELECT
  USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own tokens" ON device_tokens FOR INSERT
  WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can delete own tokens" ON device_tokens FOR DELETE
  USING (auth.uid() = user_id);
CREATE POLICY "Users can update own tokens" ON device_tokens FOR UPDATE
  USING (auth.uid() = user_id);

-- =========== REALTIME ===========
ALTER PUBLICATION supabase_realtime ADD TABLE IF NOT EXISTS messages;
ALTER PUBLICATION supabase_realtime ADD TABLE IF NOT EXISTS notifications;
ALTER PUBLICATION supabase_realtime ADD TABLE IF NOT EXISTS tasks;

-- =========== TRIGGERS ===========

DROP TRIGGER IF EXISTS update_device_tokens_updated_at ON device_tokens;
CREATE TRIGGER update_device_tokens_updated_at BEFORE UPDATE ON device_tokens
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_profiles_updated_at ON profiles;
CREATE TRIGGER update_profiles_updated_at BEFORE UPDATE ON profiles
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_appointments_updated_at ON appointments;
CREATE TRIGGER update_appointments_updated_at BEFORE UPDATE ON appointments
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_tasks_updated_at ON tasks;
CREATE TRIGGER update_tasks_updated_at BEFORE UPDATE ON tasks
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Notification trigger
CREATE OR REPLACE FUNCTION notify_new_message()
RETURNS TRIGGER SECURITY DEFINER AS $$
BEGIN
  IF NEW.receiver_id IS NOT NULL THEN
    INSERT INTO notifications (user_id, title, body, type, ref_id)
    VALUES (NEW.receiver_id, 'New Message', LEFT(NEW.content, 100), 'message', NEW.id);
  ELSIF NEW.group_id IS NOT NULL THEN
    INSERT INTO notifications (user_id, title, body, type, ref_id)
    SELECT gm.user_id, 'New Message in Group', LEFT(NEW.content, 100), 'message', NEW.id
    FROM group_members gm
    WHERE gm.group_id = NEW.group_id AND gm.user_id != NEW.sender_id;
  END IF;
  RETURN NEW;
END;
$$ language 'plpgsql';

DROP TRIGGER IF EXISTS trigger_notify_message ON messages;
CREATE TRIGGER trigger_notify_message
  AFTER INSERT ON messages
  FOR EACH ROW EXECUTE FUNCTION notify_new_message();

-- =========== TEST DATA (only if no profiles exist) ===========
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM profiles LIMIT 1) THEN

    INSERT INTO auth.users (id, email, encrypted_password, email_confirmed_at, confirmation_sent_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at, role, aud)
    VALUES
      ('a0000000-0000-0000-0000-000000000001', 'admin@clinique.com',    crypt('password123', gen_salt('bf')), NOW(), NOW(), '{"provider":"email","providers":["email"]}', '{}', NOW(), NOW(), 'authenticated', 'authenticated'),
      ('a0000000-0000-0000-0000-000000000002', 'doctor@clinique.com',   crypt('password123', gen_salt('bf')), NOW(), NOW(), '{"provider":"email","providers":["email"]}', '{}', NOW(), NOW(), 'authenticated', 'authenticated'),
      ('a0000000-0000-0000-0000-000000000003', 'nurse@clinique.com',    crypt('password123', gen_salt('bf')), NOW(), NOW(), '{"provider":"email","providers":["email"]}', '{}', NOW(), NOW(), 'authenticated', 'authenticated'),
      ('a0000000-0000-0000-0000-000000000004', 'patient@clinique.com',  crypt('password123', gen_salt('bf')), NOW(), NOW(), '{"provider":"email","providers":["email"]}', '{}', NOW(), NOW(), 'authenticated', 'authenticated');

    INSERT INTO profiles (id, full_name, role, specialty, phone, location) VALUES
      ('a0000000-0000-0000-0000-000000000001', 'Admin Clinique',    'admin',  'Administration', '+216 71 000 001', 'Tunis'),
      ('a0000000-0000-0000-0000-000000000002', 'Dr. Ahmed Ben Ali', 'doctor', 'Cardiologie',    '+216 71 000 002', 'Tunis'),
      ('a0000000-0000-0000-0000-000000000003', 'Infirmière Sarra',  'nurse',  'Soins généraux', '+216 71 000 003', 'Tunis'),
      ('a0000000-0000-0000-0000-000000000004', 'Ali Trabelsi',      'patient', NULL,             '+216 71 000 004', 'Sfax');

    INSERT INTO groups (id, name, description, created_by) VALUES
      ('b0000000-0000-0000-0000-000000000001', 'Staff Général', 'Tout le personnel de la clinique', 'a0000000-0000-0000-0000-000000000001'),
      ('b0000000-0000-0000-0000-000000000002', 'Médecins',      'Équipe médicale',                 'a0000000-0000-0000-0000-000000000002');

    INSERT INTO group_members (group_id, user_id, role) VALUES
      ('b0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000001', 'admin'),
      ('b0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000002', 'member'),
      ('b0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000003', 'member'),
      ('b0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000004', 'member'),
      ('b0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000002', 'admin'),
      ('b0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000003', 'member');

    INSERT INTO messages (sender_id, receiver_id, content, type, created_at) VALUES
      ('a0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000004', 'Bonjour Ali, votre rendez-vous est confirmé pour demain à 10h.', 'text', NOW() - INTERVAL '2 days'),
      ('a0000000-0000-0000-0000-000000000004', 'a0000000-0000-0000-0000-000000000002', 'Merci docteur, je serai là.', 'text', NOW() - INTERVAL '2 days'),
      ('a0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000004', 'Parfait, à demain !', 'text', NOW() - INTERVAL '1 day');

    INSERT INTO messages (sender_id, group_id, content, type, created_at) VALUES
      ('a0000000-0000-0000-0000-000000000001', 'b0000000-0000-0000-0000-000000000001', 'Bienvenue à tous sur Clinique Chat !', 'text', NOW() - INTERVAL '3 days'),
      ('a0000000-0000-0000-0000-000000000002', 'b0000000-0000-0000-0000-000000000001', 'Réunion staff demain à 9h.', 'text', NOW() - INTERVAL '2 days'),
      ('a0000000-0000-0000-0000-000000000003', 'b0000000-0000-0000-0000-000000000001', 'Reçu, merci.', 'text', NOW() - INTERVAL '2 days'),
      ('a0000000-0000-0000-0000-000000000004', 'b0000000-0000-0000-0000-000000000001', 'Parfait.', 'text', NOW() - INTERVAL '1 day'),
      ('a0000000-0000-0000-0000-000000000002', 'b0000000-0000-0000-0000-000000000002', 'Cas urgent: patient avec douleurs thoraciques.', 'text', NOW() - INTERVAL '2 days'),
      ('a0000000-0000-0000-0000-000000000003', 'b0000000-0000-0000-0000-000000000002', 'Je prépare la salle.', 'text', NOW() - INTERVAL '2 days');

    INSERT INTO appointments (patient_id, doctor_id, title, appointment_date, time_slot, specialty, notes, status) VALUES
      ('a0000000-0000-0000-0000-000000000004', 'a0000000-0000-0000-0000-000000000002', 'Consultation', CURRENT_DATE + 1, '10:00', 'Cardiologie', 'Bilan annuel', 'scheduled'),
      ('a0000000-0000-0000-0000-000000000004', 'a0000000-0000-0000-0000-000000000002', 'ECG', CURRENT_DATE, '14:30', 'Cardiologie', 'Suivi patient', 'confirmed'),
      ('a0000000-0000-0000-0000-000000000004', 'a0000000-0000-0000-0000-000000000002', 'Consultation', CURRENT_DATE - 7, '09:00', 'Cardiologie', 'Première visite', 'completed');

    INSERT INTO tasks (title, description, urgent, created_by, assigned_to, status, due_date) VALUES
      ('Préparer salle d''urgence', 'Nettoyer et désinfecter la salle 3', true, 'a0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000003', 'in_progress', CURRENT_DATE),
      ('Commander fournitures', 'Seringues, gants, masques', false, 'a0000000-0000-0000-0000-000000000001', NULL, 'pending', CURRENT_DATE + 7),
      ('Mise à jour dossiers', 'Dossiers des patients de la semaine', false, 'a0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000003', 'completed', CURRENT_DATE - 1);

    INSERT INTO notifications (user_id, title, body, type) VALUES
      ('a0000000-0000-0000-0000-000000000004', 'Rappel', 'Votre rendez-vous est demain à 10h', 'appointment'),
      ('a0000000-0000-0000-0000-000000000002', 'Nouveau message', 'Ali Trabelsi vous a envoyé un message', 'message'),
      ('a0000000-0000-0000-0000-000000000003', 'Tâche urgente', 'Préparer salle d''urgence', 'task');

  END IF;
END $$;
