export const POD_MEMBERSHIP_TYPES = ["REGULAR", "INVITED"] as const;

export type PodMembershipType = typeof POD_MEMBERSHIP_TYPES[number];

export const POD_MEMBERSHIP_TYPE_LABELS: Record<PodMembershipType, string> = {
  REGULAR: "POD member",
  INVITED: "Invited player",
};
