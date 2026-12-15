"use client";

import { useState } from "react";
import { useLoadingRouter } from "@/lib/loading-router";
import { ApiClientError, apiRequest } from "@/lib/client-api";
import { ActionError, Button, Field, inputClass } from "@/components/ui";
import { useActionError } from "@/lib/action-error";

export function PodSettingsForm({ pod }: { pod: { id: string; name: string; timezone: string; version: number; archivedAt: Date | string | null } }) {
  const router = useLoadingRouter();
  const [pending, setPending] = useState(false);
  const { clearError, showError, errorFor } = useActionError();
  async function save(formData: FormData) {
    setPending(true); clearError();
    try {
      await apiRequest(`/api/v1/pods/${pod.id}`, { method: "PATCH", body: JSON.stringify({ name: formData.get("name"), timezone: formData.get("timezone"), version: pod.version }) });
      router.refresh();
    } catch (cause) { showError("save", cause instanceof ApiClientError ? cause.message : "Could not update the POD."); }
    finally { setPending(false); }
  }
  async function archive() {
    if (!pod.archivedAt && !window.confirm("Archive this POD? Members immediately lose normal access until it is restored.")) return;
    setPending(true); clearError();
    try {
      await apiRequest(`/api/v1/pods/${pod.id}`, { method: "DELETE", body: JSON.stringify({ version: pod.version, archived: !pod.archivedAt }) });
      if (pod.archivedAt) router.refresh(); else router.push("/dashboard");
    } catch (cause) { showError("archive", cause instanceof ApiClientError ? cause.message : "Could not update the POD."); }
    finally { setPending(false); }
  }
  return <div className="grid gap-8"><form action={save} className="grid gap-5"><Field label="POD name"><input name="name" required defaultValue={pod.name} maxLength={80} className={inputClass} /></Field><Field label="IANA timezone"><input name="timezone" required defaultValue={pod.timezone} maxLength={80} className={inputClass} placeholder="America/Argentina/Buenos_Aires" /></Field><Button disabled={pending}>Save POD</Button><ActionError message={errorFor("save")} /></form><div className="border-t border-white/8 pt-6"><h3 className="font-semibold">{pod.archivedAt ? "Restore POD" : "Archive POD"}</h3><p className="mt-1 mb-4 text-xs leading-5 text-stone-500">History remains intact. Archiving removes the POD from normal dashboards and blocks member access.</p><Button type="button" variant={pod.archivedAt ? "secondary" : "danger"} disabled={pending} onClick={archive}>{pod.archivedAt ? "Restore POD" : "Archive POD"}</Button><ActionError message={errorFor("archive")} className="mt-2" /></div></div>;
}
