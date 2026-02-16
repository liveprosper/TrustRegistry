;; title: TrustRegistry
;; version: 1.0.0
;; summary: Cross-protocol trustworthiness oracle with weighted scoring
;; description: Aggregates immutable credibility scores across all network interactions
;;              with weighted scoring and historical performance tracking

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-score (err u102))
(define-constant err-invalid-weight (err u103))
(define-constant err-protocol-exists (err u104))
(define-constant err-unauthorized (err u105))

;; Score must be between 0-100
(define-constant min-score u0)
(define-constant max-score u100)

;; Weight must be between 1-100 (percentage)
(define-constant min-weight u1)
(define-constant max-weight u100)

;; data vars
(define-data-var protocol-count uint u0)

;; data maps

;; Track registered protocols with their weights
(define-map protocols
    { protocol-id: (string-ascii 64) }
    {
        name: (string-ascii 128),
        weight: uint,
        enabled: bool,
        registered-at: uint
    }
)

;; Track trust scores for each entity on each protocol
(define-map trust-scores
    {
        entity: principal,
        protocol-id: (string-ascii 64)
    }
    {
        score: uint,
        interaction-count: uint,
        last-updated: uint,
        historical-average: uint
    }
)

;; Track aggregated trust scores for each entity
(define-map aggregated-scores
    { entity: principal }
    {
        weighted-score: uint,
        total-interactions: uint,
        protocol-count: uint,
        last-calculated: uint
    }
)

;; Track interaction history for transparency
(define-map interaction-history
    {
        entity: principal,
        interaction-id: uint
    }
    {
        protocol-id: (string-ascii 64),
        score: uint,
        timestamp: uint,
        metadata: (string-ascii 256)
    }
)

;; Track interaction count per entity for ID generation
(define-map entity-interaction-count
    { entity: principal }
    { count: uint }
)

;; Track protocol administrators
(define-map protocol-admins
    {
        protocol-id: (string-ascii 64),
        admin: principal
    }
    { authorized: bool }
)

;; private functions

;; Calculate weighted average score for an entity
(define-private (calculate-weighted-score (entity principal))
    (let
        (
            (current-agg (default-to
                { weighted-score: u0, total-interactions: u0, protocol-count: u0, last-calculated: u0 }
                (map-get? aggregated-scores { entity: entity })
            ))
        )
        (ok (get weighted-score current-agg))
    )
)

;; Update historical average for a trust score
(define-private (update-historical-average (old-avg uint) (new-score uint) (interaction-count uint))
    (if (is-eq interaction-count u0)
        new-score
        (/ (+ (* old-avg interaction-count) new-score) (+ interaction-count u1))
    )
)

;; read only functions

;; Get protocol information
(define-read-only (get-protocol (protocol-id (string-ascii 64)))
    (ok (map-get? protocols { protocol-id: protocol-id }))
)

;; Get trust score for entity on specific protocol
(define-read-only (get-trust-score (entity principal) (protocol-id (string-ascii 64)))
    (ok (map-get? trust-scores { entity: entity, protocol-id: protocol-id }))
)

;; Get aggregated trust score for entity
(define-read-only (get-aggregated-score (entity principal))
    (ok (map-get? aggregated-scores { entity: entity }))
)

;; Get interaction history entry
(define-read-only (get-interaction (entity principal) (interaction-id uint))
    (ok (map-get? interaction-history { entity: entity, interaction-id: interaction-id }))
)

;; Get total protocol count
(define-read-only (get-protocol-count)
    (ok (var-get protocol-count))
)

;; Check if address is protocol admin
(define-read-only (is-protocol-admin (protocol-id (string-ascii 64)) (admin principal))
    (ok (default-to false (get authorized (map-get? protocol-admins { protocol-id: protocol-id, admin: admin }))))
)

;; Get entity interaction count
(define-read-only (get-entity-interaction-count (entity principal))
    (ok (default-to u0 (get count (map-get? entity-interaction-count { entity: entity }))))
)

;; public functions

;; Register a new protocol (owner only)
(define-public (register-protocol (protocol-id (string-ascii 64)) (name (string-ascii 128)) (weight uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? protocols { protocol-id: protocol-id })) err-protocol-exists)
        (asserts! (and (>= weight min-weight) (<= weight max-weight)) err-invalid-weight)

        (map-set protocols
            { protocol-id: protocol-id }
            {
                name: name,
                weight: weight,
                enabled: true,
                registered-at: stacks-block-height
            }
        )

        (var-set protocol-count (+ (var-get protocol-count) u1))
        (ok true)
    )
)

;; Update protocol weight (owner only)
(define-public (update-protocol-weight (protocol-id (string-ascii 64)) (new-weight uint))
    (let
        (
            (protocol-data (unwrap! (map-get? protocols { protocol-id: protocol-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (and (>= new-weight min-weight) (<= new-weight max-weight)) err-invalid-weight)

        (map-set protocols
            { protocol-id: protocol-id }
            (merge protocol-data { weight: new-weight })
        )
        (ok true)
    )
)

;; Enable/disable protocol (owner only)
(define-public (set-protocol-status (protocol-id (string-ascii 64)) (enabled bool))
    (let
        (
            (protocol-data (unwrap! (map-get? protocols { protocol-id: protocol-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        (map-set protocols
            { protocol-id: protocol-id }
            (merge protocol-data { enabled: enabled })
        )
        (ok true)
    )
)

;; Add protocol administrator
(define-public (add-protocol-admin (protocol-id (string-ascii 64)) (admin principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-some (map-get? protocols { protocol-id: protocol-id })) err-not-found)

        (map-set protocol-admins
            { protocol-id: protocol-id, admin: admin }
            { authorized: true }
        )
        (ok true)
    )
)

;; Remove protocol administrator
(define-public (remove-protocol-admin (protocol-id (string-ascii 64)) (admin principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        (map-set protocol-admins
            { protocol-id: protocol-id, admin: admin }
            { authorized: false }
        )
        (ok true)
    )
)

;; Submit trust score for an entity (protocol admin only)
(define-public (submit-trust-score
    (entity principal)
    (protocol-id (string-ascii 64))
    (score uint)
    (metadata (string-ascii 256)))
    (let
        (
            (protocol-data (unwrap! (map-get? protocols { protocol-id: protocol-id }) err-not-found))
            (is-admin (unwrap! (is-protocol-admin protocol-id tx-sender) err-unauthorized))
            (current-score (default-to
                { score: u0, interaction-count: u0, last-updated: u0, historical-average: u0 }
                (map-get? trust-scores { entity: entity, protocol-id: protocol-id })
            ))
            (current-interaction-count (get interaction-count current-score))
            (new-historical-avg (update-historical-average
                (get historical-average current-score)
                score
                current-interaction-count))
            (entity-int-count (default-to u0 (get count (map-get? entity-interaction-count { entity: entity }))))
        )
        (asserts! (get enabled protocol-data) err-not-found)
        (asserts! is-admin err-unauthorized)
        (asserts! (and (>= score min-score) (<= score max-score)) err-invalid-score)

        ;; Update trust score for this protocol
        (map-set trust-scores
            { entity: entity, protocol-id: protocol-id }
            {
                score: score,
                interaction-count: (+ current-interaction-count u1),
                last-updated: stacks-block-height,
                historical-average: new-historical-avg
            }
        )

        ;; Record interaction history
        (map-set interaction-history
            { entity: entity, interaction-id: entity-int-count }
            {
                protocol-id: protocol-id,
                score: score,
                timestamp: stacks-block-height,
                metadata: metadata
            }
        )

        ;; Update entity interaction count
        (map-set entity-interaction-count
            { entity: entity }
            { count: (+ entity-int-count u1) }
        )

        ;; Recalculate aggregated score
        (recalculate-aggregated-score entity)
    )
)

;; Recalculate aggregated weighted score for an entity
(define-public (recalculate-aggregated-score (entity principal))
    (begin
        (let
            (
                ;; This is a simplified calculation
                ;; In production, you'd iterate through all protocols
                (current-agg (default-to
                    { weighted-score: u0, total-interactions: u0, protocol-count: u0, last-calculated: u0 }
                    (map-get? aggregated-scores { entity: entity })
                ))
            )
            ;; For now, we'll just update the timestamp
            ;; A more complete implementation would aggregate across all protocols
            (map-set aggregated-scores
                { entity: entity }
                (merge current-agg { last-calculated: stacks-block-height })
            )
        )
        (ok true)
    )
)

;; Batch update for recalculating specific entity score with protocol data
(define-public (update-aggregated-score-with-protocols
    (entity principal)
    (protocol-scores (list 10 { protocol-id: (string-ascii 64), weight: uint, score: uint })))
    (let
        (
            (total-weighted-score (fold calculate-weighted-sum protocol-scores u0))
            (total-weight (fold sum-weights protocol-scores u0))
            (final-score (if (> total-weight u0) (/ total-weighted-score total-weight) u0))
            (total-interactions (default-to u0 (get count (map-get? entity-interaction-count { entity: entity }))))
        )
        (map-set aggregated-scores
            { entity: entity }
            {
                weighted-score: final-score,
                total-interactions: total-interactions,
                protocol-count: (len protocol-scores),
                last-calculated: stacks-block-height
            }
        )
        (ok final-score)
    )
)

;; Helper fold function to calculate weighted sum
(define-private (calculate-weighted-sum
    (item { protocol-id: (string-ascii 64), weight: uint, score: uint })
    (accumulator uint))
    (+ accumulator (* (get weight item) (get score item)))
)

;; Helper fold function to sum weights
(define-private (sum-weights
    (item { protocol-id: (string-ascii 64), weight: uint, score: uint })
    (accumulator uint))
    (+ accumulator (get weight item))
)
