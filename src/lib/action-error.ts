"use client";

import { useState } from "react";

export function useActionError() {
  const [error, setError] = useState<{ action: string; message: string }>();

  return {
    clearError: () => setError(undefined),
    showError: (action: string, message: string) => setError({ action, message }),
    errorFor: (action: string) => error?.action === action ? error.message : undefined,
  };
}
