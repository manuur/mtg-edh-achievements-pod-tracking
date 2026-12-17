ALTER TABLE app.pod_memberships
  ADD COLUMN membership_type text NOT NULL DEFAULT 'REGULAR',
  ADD CONSTRAINT pod_memberships_type_valid CHECK (
    membership_type = 'REGULAR' OR (membership_type = 'INVITED' AND role = 'GUEST')
  );
--> statement-breakpoint
CREATE OR REPLACE VIEW api.pod_memberships WITH (security_invoker = true) AS
SELECT pod_id, player_id, role, status, created_at, updated_at, archived_at, version, membership_type
FROM app.pod_memberships;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION private.validate_membership_identity()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, app
AS $$
BEGIN
  IF NEW.role IN ('ADMIN', 'EDITOR') THEN
    IF NOT EXISTS (
      SELECT 1 FROM app.players player
      WHERE player.id = NEW.player_id AND player.auth_user_id IS NOT NULL AND player.archived_at IS NULL
    ) THEN
      RAISE EXCEPTION 'editor and administrator roles require a claimed active player'
        USING ERRCODE = '23514', CONSTRAINT = 'elevated_membership_requires_claimed_player';
    END IF;
    -- Existing role updates, including Superadmin takeover, can promote an invitee.
    IF TG_OP = 'UPDATE' AND OLD.membership_type = 'INVITED' AND NEW.membership_type = 'INVITED' THEN
      NEW.membership_type := 'REGULAR';
    END IF;
  END IF;
  RETURN NEW;
END
$$;
--> statement-breakpoint
CREATE FUNCTION api.add_pod_member(
  p_pod_id uuid,
  p_actor_player_id uuid,
  p_display_name text,
  p_claim_email text,
  p_role app.pod_role,
  p_membership_type text
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, app, private, api
AS $$
DECLARE
  v_player_id uuid;
BEGIN
  IF p_membership_type IS NULL OR p_membership_type NOT IN ('REGULAR', 'INVITED')
    OR (p_membership_type = 'INVITED' AND p_role IS DISTINCT FROM 'GUEST') THEN
    RAISE EXCEPTION 'choose a valid player type and use Guest access for invited players'
      USING ERRCODE = '23514';
  END IF;

  -- The existing RPC checks POD admin access and upserts the membership in this transaction.
  v_player_id := api.add_pod_member(p_pod_id, p_actor_player_id, p_display_name, p_claim_email, p_role);
  UPDATE app.pod_memberships
  SET membership_type = p_membership_type
  WHERE pod_id = p_pod_id AND player_id = v_player_id AND membership_type IS DISTINCT FROM p_membership_type;
  IF FOUND THEN
    INSERT INTO app.audit_events (pod_id, actor_player_id, action, entity_type, entity_id, metadata)
    VALUES (p_pod_id, p_actor_player_id, 'MEMBER_UPDATED', 'player', v_player_id::text,
      jsonb_build_object('membershipType', p_membership_type));
  END IF;
  RETURN v_player_id;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION api.add_pod_member(uuid, uuid, text, text, app.pod_role, text) FROM PUBLIC;
--> statement-breakpoint
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN
    GRANT EXECUTE ON FUNCTION api.add_pod_member(uuid, uuid, text, text, app.pod_role, text) TO authenticated;
  END IF;
END
$$;
