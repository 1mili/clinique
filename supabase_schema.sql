-- =============================================================
-- CLINIQUE CHAT - Complete Schema
-- Execute in Supabase SQL Editor
-- =============================================================
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";

-- =============================================================
-- PROFILES
-- =============================================================
CREATE TABLE profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name TEXT NOT NULL,
  avatar_url TEXT,
  role TEXT NOT NULL CHECK (role IN ('doctor', 'nurse', 'admin', 'patient')),
  specialty TEXT,
  phone TEXT,
  location TEXT,
  public_key TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- =============================================================
-- GROUPS (e.g. "Doctors", "Nurses", "All Staff")
-- =============================================================
CREATE TABLE groups (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  description TEXT,
  created_by UUID NOT NULL REFERENCES profiles(id),
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE group_members (
  group_id UUID NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  role TEXT NOT NULL DEFAULT 'member' CHECK (role IN ('admin', 'member')),
  joined_at TIMESTAMPTZ DEFAULT NOW(),
  PRIMARY KEY (group_id, user_id)
);

-- =============================================================
-- MESSAGES (private + group + files + E2EE)
-- =============================================================
CREATE TABLE messages (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  sender_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  receiver_id UUID REFERENCES profiles(id) ON DELETE CASCADE,
  group_id UUID REFERENCES groups(id) ON DELETE CASCADE,
  content TEXT NOT NULL,
  encrypted BOOLEAN DEFAULT false,
  file_url TEXT,
  file_type TEXT,
  file_name TEXT,
  file_size BIGINT,
  voice_url TEXT,
  voice_duration NUMERIC,
  mentions TEXT[] DEFAULT '{}',
  type TEXT NOT NULL DEFAULT 'text' CHECK (type IN ('text','image','video','file','voice')),
  reply_to UUID REFERENCES messages(id),
  forwarded_from UUID REFERENCES messages(id),
  read_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  CHECK (
    (receiver_id IS NOT NULL AND group_id IS NULL) OR
    (receiver_id IS NULL AND group_id IS NOT NULL)
  )
);

-- =============================================================
-- APPOINTMENTS
-- =============================================================
CREATE TABLE appointments (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  patient_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  doctor_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  title TEXT NOT NULL DEFAULT 'Consultation',
  appointment_date DATE NOT NULL,
  time_slot TIME NOT NULL,
  specialty TEXT,
  notes TEXT,
  status TEXT NOT NULL DEFAULT 'scheduled' CHECK (status IN ('scheduled','confirmed','completed','cancelled')),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- =============================================================
-- TASKS (urgent tasks)
-- =============================================================
CREATE TABLE tasks (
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

-- =============================================================
-- NOTIFICATIONS
-- =============================================================
CREATE TABLE notifications (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  body TEXT,
  type TEXT NOT NULL DEFAULT 'message' CHECK (type IN ('message','appointment','task','system')),
  ref_id UUID,
  read BOOLEAN DEFAULT false,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- =============================================================
-- INDEXES
-- =============================================================
CREATE INDEX idx_profiles_role ON profiles(role);
CREATE INDEX idx_group_members_user ON group_members(user_id);
CREATE INDEX idx_messages_receiver ON messages(receiver_id);
CREATE INDEX idx_messages_group ON messages(group_id);
CREATE INDEX idx_messages_sender ON messages(sender_id);
CREATE INDEX idx_messages_created ON messages(created_at DESC);
CREATE INDEX idx_messages_type ON messages(type);
CREATE INDEX idx_appointments_date ON appointments(appointment_date);
CREATE INDEX idx_appointments_patient ON appointments(patient_id);
CREATE INDEX idx_appointments_doctor ON appointments(doctor_id);
CREATE INDEX idx_tasks_urgent ON tasks(urgent) WHERE urgent = true;
CREATE INDEX idx_tasks_assigned ON tasks(assigned_to);
CREATE INDEX idx_notifications_user ON notifications(user_id, read);
CREATE INDEX idx_notifications_created ON notifications(created_at DESC);

-- =============================================================
-- DEVICE TOKENS (for push notifications)
-- =============================================================
CREATE TABLE device_tokens (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  token TEXT NOT NULL,
  platform TEXT NOT NULL CHECK (platform IN ('android', 'ios', 'web')),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_device_tokens_user ON device_tokens(user_id);

-- RLS
ALTER TABLE device_tokens ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own tokens" ON device_tokens FOR SELECT
  USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own tokens" ON device_tokens FOR INSERT
  WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can delete own tokens" ON device_tokens FOR DELETE
  USING (auth.uid() = user_id);
CREATE POLICY "Users can update own tokens" ON device_tokens FOR UPDATE
  USING (auth.uid() = user_id);

-- =============================================================
-- AUTO-UPDATE TRIGGER FUNCTION (defined before first use)
-- =============================================================
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN NEW.updated_at = NOW(); RETURN NEW; END;
$$ language 'plpgsql';

CREATE TRIGGER update_device_tokens_updated_at BEFORE UPDATE ON device_tokens
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- =============================================================
-- PUSH NOTIFICATION WEBHOOK
-- =============================================================
-- To send push notifications via FCM, set up a Database Webhook
-- in Supabase Dashboard > Database > Webhooks:
--   Name: send-push-notification
--   Table: notifications
--   Event: INSERT
--   Webhook URL: https://iqymmaevavzbvvalwlay.supabase.co/functions/v1/send-push
--   HTTP method: POST
--   Headers: { "Authorization": "Bearer <your-supabase-anon-key>" }
--   Body: {
--     "user_id": "{{record.user_id}}",
--     "title": "{{record.title}}",
--     "body": "{{record.body}}",
--     "type": "{{record.type}}",
--     "ref_id": "{{record.ref_id}}"
--   }
--
-- Also set Edge Function secret FCM_SERVER_KEY:
--   Go to Supabase Dashboard > Edge Functions > send-push > Secrets
--   Add FCM_SERVER_KEY = <your FCM server key from Firebase Cloud Messaging>

-- Full-text search on messages
CREATE INDEX idx_messages_search ON messages USING GIN(to_tsvector('english', content));

-- =============================================================
-- ROW LEVEL SECURITY
-- =============================================================
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE groups ENABLE ROW LEVEL SECURITY;
ALTER TABLE group_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE appointments ENABLE ROW LEVEL SECURITY;
ALTER TABLE tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;

-- PROFILES
CREATE POLICY "Anyone can view profiles" ON profiles FOR SELECT USING (true);
CREATE POLICY "Users can insert own profile" ON profiles FOR INSERT WITH CHECK (auth.uid() = id);
CREATE POLICY "Users can update own profile" ON profiles FOR UPDATE USING (auth.uid() = id);
CREATE POLICY "Admins can update any profile" ON profiles FOR UPDATE
  USING (auth.uid() IN (SELECT id FROM profiles WHERE role = 'admin'));

-- GROUPS
CREATE POLICY "Members can view groups" ON groups FOR SELECT
  USING (EXISTS (SELECT 1 FROM group_members WHERE group_id = id AND user_id = auth.uid()));
CREATE POLICY "Admins can create groups" ON groups FOR INSERT
  WITH CHECK (auth.uid() = created_by);
CREATE POLICY "Admins can update groups" ON groups FOR UPDATE
  USING (auth.uid() = created_by);

-- GROUP MEMBERS
CREATE POLICY "Members can view members" ON group_members FOR SELECT
  USING (EXISTS (SELECT 1 FROM group_members gm WHERE gm.group_id = group_members.group_id AND gm.user_id = auth.uid()));
CREATE POLICY "Admins can manage members" ON group_members FOR INSERT
  WITH CHECK (EXISTS (SELECT 1 FROM group_members gm WHERE gm.group_id = group_members.group_id AND gm.user_id = auth.uid() AND gm.role = 'admin'));
CREATE POLICY "Admins can remove members" ON group_members FOR DELETE
  USING (EXISTS (SELECT 1 FROM group_members gm WHERE gm.group_id = group_members.group_id AND gm.user_id = auth.uid() AND gm.role = 'admin'));

-- MESSAGES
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

-- APPOINTMENTS
CREATE POLICY "Participants can view appointments" ON appointments FOR SELECT
  USING (auth.uid() = patient_id OR auth.uid() = doctor_id);
CREATE POLICY "Staff can create appointments" ON appointments FOR INSERT
  WITH CHECK (auth.uid() = patient_id OR auth.uid() = doctor_id);
CREATE POLICY "Participants can update appointments" ON appointments FOR UPDATE
  USING (auth.uid() = patient_id OR auth.uid() = doctor_id);

-- TASKS
CREATE POLICY "Users can view tasks" ON tasks FOR SELECT
  USING (auth.uid() = created_by OR auth.uid() = assigned_to OR EXISTS (
    SELECT 1 FROM profiles WHERE id = auth.uid() AND role IN ('admin', 'doctor')
  ));
CREATE POLICY "Users can create tasks" ON tasks FOR INSERT
  WITH CHECK (auth.uid() = created_by);
CREATE POLICY "Users can update tasks" ON tasks FOR UPDATE
  USING (auth.uid() = created_by OR auth.uid() = assigned_to);

-- NOTIFICATIONS
CREATE POLICY "Users can view own notifications" ON notifications FOR SELECT
  USING (auth.uid() = user_id);
CREATE POLICY "System can create notifications" ON notifications FOR INSERT
  WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can mark read" ON notifications FOR UPDATE
  USING (auth.uid() = user_id);

-- =============================================================
-- ENABLE REALTIME
-- =============================================================
ALTER PUBLICATION supabase_realtime ADD TABLE messages;
ALTER PUBLICATION supabase_realtime ADD TABLE notifications;
ALTER PUBLICATION supabase_realtime ADD TABLE tasks;

-- =============================================================
-- NOTIFICATION TRIGGER (auto-create on new message)
-- =============================================================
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

CREATE TRIGGER trigger_notify_message
  AFTER INSERT ON messages
  FOR EACH ROW EXECUTE FUNCTION notify_new_message();

-- =============================================================
-- UPDATED-AT TRIGGERS (profiles, appointments, tasks)
-- =============================================================
CREATE TRIGGER update_profiles_updated_at BEFORE UPDATE ON profiles
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_appointments_updated_at BEFORE UPDATE ON appointments
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_tasks_updated_at BEFORE UPDATE ON tasks
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
