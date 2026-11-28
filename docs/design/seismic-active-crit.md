# Seismic active crit rework (#908)

Working plan: all tiers become active pulses. Base remains 640px/4.2s/8s cooldown. Specialization adds +75pp incoming crit on revealed targets. Mastery and Signature use 960px/6.3s/8s. Signature adds another +75pp while the revealed target is unalerted, checked per incoming hit. Remove old +20pp and passive/toggle behavior. Keep global chance tiers and x2 baseline unchanged.

Unalerted means not currently aware of or engaged with any hostile target. Search and pack-alert response count as alerted. Idle/patrolling does not. Add a read-only enemy awareness query, without changing AI or making Seismic alert enemies.

Pending: implementation, behavior-specific awareness mapping, saved-tier compatibility, descriptions/tests, all-tier working visual preview before visual commit, video, CI and independent exact-head review.
