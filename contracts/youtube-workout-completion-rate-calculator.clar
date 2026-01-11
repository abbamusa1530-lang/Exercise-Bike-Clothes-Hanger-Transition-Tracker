;; title: youtube-workout-completion-rate-calculator
;; version: 1.0.0
;; summary: Track the relationship between started and completed YouTube workouts.
;; description: This contract records workout sessions started and completed per user
;;              and exposes aggregate completion statistics across all users.

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; DATA DEFINITIONS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; A per-user record of workout behavior.
(define-map user-workout-stats
  ((user principal))
  ((total-started uint)
   (total-completed uint)
   (last-updated uint)))

;; Aggregate totals across all users. These are coarse but cheap to query.
(define-data-var total-started-all uint u0)
(define-data-var total-completed-all uint u0)
(define-data-var total-users uint u0)

;; Track whether a user has an existing stats entry so that we can keep
;; total-users accurate without scanning maps.
(define-map known-user
  ((user principal))
  ((seen bool)))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; CONSTANTS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-constant ERR-NON-POSITIVE-AMOUNT (err u100))
(define-constant ERR-NO-STARTED-SESSIONS (err u101))
(define-constant ERR-NOT-FOUND (err u102))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; HELPERS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-read-only (get-current-block)
  (ok block-height))

(define-private (ensure-positive (amount uint))
  (if (> amount u0)
      (ok amount)
      ERR-NON-POSITIVE-AMOUNT))

(define-private (get-or-init-user (who principal))
  (let
    (
      (existing (map-get? user-workout-stats ((user who))))
    )
    (match existing
      stats (ok stats)
      (begin
        ;; New user: initialise them with zeros and bump total-users if
        ;; they have never been seen before.
        (let
          ((seen-entry (map-get? known-user ((user who)))))
          (match seen-entry
            se
            (begin
              ;; Already counted as a user; just insert fresh stats.
              (map-set user-workout-stats
                ((user who))
                ((total-started u0)
                 (total-completed u0)
                 (last-updated block-height)))
              (ok
                {
                  total-started: u0,
                  total-completed: u0,
                  last-updated: block-height
                }))
            (begin
              ;; First time we see this user at all: record them and bump
              ;; the total-users counter.
              (map-set known-user ((user who)) ((seen true)))
              (var-set total-users (+ (var-get total-users) u1))
              (map-set user-workout-stats
                ((user who))
                ((total-started u0)
                 (total-completed u0)
                 (last-updated block-height)))
              (ok
                {
                  total-started: u0,
                  total-completed: u0,
                  last-updated: block-height
                })))))))

(define-private (update-user-stats
  (who principal)
  (delta-started uint)
  (delta-completed uint))
  (begin
    (match (get-or-init-user who)
      stats
      (let
        (
          (new-started (+ (get total-started stats) delta-started))
          (new-completed (+ (get total-completed stats) delta-completed))
        )
        (map-set user-workout-stats
          ((user who))
          ((total-started new-started)
           (total-completed new-completed)
           (last-updated block-height)))
        (var-set total-started-all (+ (var-get total-started-all) delta-started))
        (var-set total-completed-all (+ (var-get total-completed-all) delta-completed))
        (ok true))
      ERR-NOT-FOUND)))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; PUBLIC FUNCTIONS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; Start a workout session. The caller declares how many distinct
;; workout videos they are about to start.
(define-public (start-workouts (count uint))
  (begin
    (try! (ensure-positive count))
    (try! (update-user-stats tx-sender count u0))
    (ok count)))

;; Complete a workout session. The caller declares how many of their
;; previously started videos they actually finished.
(define-public (complete-workouts (count uint))
  (begin
    (try! (ensure-positive count))
    (try! (update-user-stats tx-sender u0 count))
    (ok count)))

;; Convenience function that records both a batch of started and
;; completed workouts in one transaction.
(define-public (record-session (started uint) (completed uint))
  (begin
    (try! (ensure-positive started))
    ;; It is acceptable for completed to be zero here as some sessions
    ;; may be abandoned; only require started to be positive.
    (try! (update-user-stats tx-sender started completed))
    (ok { started: started, completed: completed })))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; READ-ONLY FUNCTIONS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-read-only (get-user-stats (who principal))
  (match (map-get? user-workout-stats ((user who)))
    stats (ok stats)
    ERR-NOT-FOUND))

(define-read-only (get-aggregate-stats)
  (ok
    {
      total-started: (var-get total-started-all),
      total-completed: (var-get total-completed-all),
      total-users: (var-get total-users)
    }))

;; Compute completion rate for a single user as a rational pair
;; (numerator, denominator). The caller is responsible for doing any
;; fixed-point math they need on top.
(define-read-only (get-user-completion-rate (who principal))
  (match (map-get? user-workout-stats ((user who)))
    stats
    (let
      (
        (started (get total-started stats))
        (completed (get total-completed stats))
      )
      (if (is-eq started u0)
          ERR-NO-STARTED-SESSIONS
          (ok { numerator: completed, denominator: started })))
    ERR-NOT-FOUND))

;; Compute global completion rate across all users.
(define-read-only (get-global-completion-rate)
  (let
    (
      (started (var-get total-started-all))
      (completed (var-get total-completed-all))
    )
    (if (is-eq started u0)
        ERR-NO-STARTED-SESSIONS
        (ok { numerator: completed, denominator: started }))))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; PRIVATE / INTERNAL HELPERS (NOT EXPOSED)
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
