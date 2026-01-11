;; title: space-optimization-vs-usage-frequency-paradox
;; version: 1.0.0
;; summary: Model the tension between equipment space cost and usage frequency.
;; description: Tracks intended vs actual usage for bulky equipment and computes
;;              a paradox score that grows when space cost stays high but use
;;              drops, symbolising the transformation into an obstacle.

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; DATA DEFINITIONS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; Each user can register a single piece of equipment for simplicity.
(define-map user-equipment
  ((owner principal))
  ((label (string-ascii 64))
   (intended-weekly-usage uint)
   (space-cost uint)
   (actual-weekly-usage uint)
   (paradox-score uint)
   (last-updated uint)))

(define-map known-equipment-owner
  ((owner principal))
  ((tracked bool)))

(define-data-var total-equipment uint u0)
(define-data-var total-paradox-score uint u0)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; CONSTANTS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-constant ERR-EQUIPMENT-EXISTS (err u200))
(define-constant ERR-EQUIPMENT-NOT-FOUND (err u201))
(define-constant ERR-NON-POSITIVE (err u202))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; PRIVATE HELPERS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-private (ensure-positive (value uint))
  (if (> value u0) (ok value) ERR-NON-POSITIVE))

(define-private (compute-paradox-delta
  (intended uint)
  (actual uint)
  (space-cost uint))
  ;; Very simple scoring rule:
  ;; - If actual >= intended, no new paradox: score delta is zero.
  ;; - If actual < intended, we increase score in proportion to the
  ;;   shortfall and the current space cost.
  (if (>= actual intended)
      (ok u0)
      (ok (* (- intended actual) space-cost))))

(define-private (apply-usage-update
  (who principal)
  (new-actual uint))
  (let
    (
      (maybe (map-get? user-equipment ((owner who))))
    )
    (match maybe
      eq
      (let
        (
          (intended (get intended-weekly-usage eq))
          (space (get space-cost eq))
          (old-paradox (get paradox-score eq))
        )
        (match (compute-paradox-delta intended new-actual space)
          delta
          (let
            (
              (new-paradox (+ old-paradox delta))
            )
            (map-set user-equipment
              ((owner who))
              ((label (get label eq))
               (intended-weekly-usage intended)
               (space-cost space)
               (actual-weekly-usage new-actual)
               (paradox-score new-paradox)
               (last-updated block-height)))
            (var-set total-paradox-score
              (+ (var-get total-paradox-score) delta))
            (ok new-paradox))))
      ERR-EQUIPMENT-NOT-FOUND)))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; PUBLIC FUNCTIONS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; Register a new piece of equipment associated with the caller.
;; A caller can only register once; subsequent attempts return an error.
(define-public (register-equipment
  (label (string-ascii 64))
  (intended-weekly-usage uint)
  (space-cost uint))
  (begin
    (try! (ensure-positive intended-weekly-usage))
    (try! (ensure-positive space-cost))
    (let
      (
        (existing (map-get? user-equipment ((owner tx-sender))))
      )
      (match existing
        eq ERR-EQUIPMENT-EXISTS
        (begin
          (map-set user-equipment
            ((owner tx-sender))
            ((label label)
             (intended-weekly-usage intended-weekly-usage)
             (space-cost space-cost)
             (actual-weekly-usage u0)
             (paradox-score u0)
             (last-updated block-height)))
          (match (map-get? known-equipment-owner ((owner tx-sender)))
            known
            ;; Already counted
            (ok true)
            (begin
              (map-set known-equipment-owner ((owner tx-sender)) ((tracked true)))
              (var-set total-equipment (+ (var-get total-equipment) u1))
              (ok true)))))))

;; Update the actual weekly usage for the caller's equipment.
;; This will also adjust the paradox score.
(define-public (update-usage (actual-weekly-usage uint))
  (begin
    ;; Zero is allowed here because a user may stop using the
    ;; equipment entirely, which is precisely what we want to model.
    (match (apply-usage-update tx-sender actual-weekly-usage)
      score (ok score)
      err err)))

;; Explicitly adjust the space cost, e.g. when the equipment is moved
;; to a different room or folded away.
(define-public (update-space-cost (space-cost uint))
  (begin
    (try! (ensure-positive space-cost))
    (let
      (
        (maybe (map-get? user-equipment ((owner tx-sender))))
      )
      (match maybe
        eq
        (begin
          (map-set user-equipment
            ((owner tx-sender))
            ((label (get label eq))
             (intended-weekly-usage (get intended-weekly-usage eq))
             (space-cost space-cost)
             (actual-weekly-usage (get actual-weekly-usage eq))
             (paradox-score (get paradox-score eq))
             (last-updated block-height)))
          (ok true))
        ERR-EQUIPMENT-NOT-FOUND))))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; READ-ONLY FUNCTIONS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-read-only (get-equipment (who principal))
  (match (map-get? user-equipment ((owner who)))
    eq (ok eq)
    ERR-EQUIPMENT-NOT-FOUND))

(define-read-only (get-paradox-score (who principal))
  (match (map-get? user-equipment ((owner who)))
    eq (ok (get paradox-score eq))
    ERR-EQUIPMENT-NOT-FOUND))

(define-read-only (get-aggregate-paradox)
  (ok
    {
      total-equipment: (var-get total-equipment),
      total-paradox-score: (var-get total-paradox-score)
    }))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; PRIVATE / DEBUG HELPERS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
