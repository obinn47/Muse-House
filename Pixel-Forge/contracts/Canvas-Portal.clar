;; ArtForge - Decentralized Digital Art Gallery Platform
;; A blockchain-based art collection and gallery management system

;; Constants
(define-constant PLATFORM_CURATOR tx-sender)
(define-constant ERR_FORBIDDEN (err u100))
(define-constant ERR_ARTWORK_MISSING (err u101))
(define-constant ERR_ARTWORK_DUPLICATE (err u102))
(define-constant ERR_BAD_REQUEST (err u103))
(define-constant ERR_GALLERY_MISSING (err u104))
(define-constant ERR_NO_RIGHTS (err u105))
(define-constant ERR_GALLERY_CLOSED (err u106))
(define-constant ERR_AUTHENTICATION_FAILED (err u107))

;; Data structures
(define-map art-galleries 
    { gallery-id: uint } 
    { 
        curator: principal,
        title: (string-ascii 64),
        opened-at: uint,
        is-closed: bool,
        visitor-count: uint
    }
)

(define-map gallery-artworks
    { gallery-id: uint, artwork-id: (string-ascii 32) }
    {
        piece-hash: (buff 32),
        description: (string-ascii 256),
        minted-at: uint,
        last-viewed: uint,
        rarity-tier: uint
    }
)

(define-map curator-rights
    { gallery-id: uint, collaborator: principal }
    { 
        role-level: uint,
        appointed-at: uint,
        appointed-by: principal
    }
)

(define-map collaborator-galleries
    { collaborator: principal }
    { gallery-roster: (list 100 uint) }
)

;; Data variables
(define-data-var next-gallery-id uint u1)
(define-data-var platform-frozen bool false)

;; Role levels
(define-constant ROLE_VIEWER u1)
(define-constant ROLE_CONTRIBUTOR u2)
(define-constant ROLE_CURATOR u3)

;; Private functions
(define-private (is-platform-curator)
    (is-eq tx-sender PLATFORM_CURATOR)
)

(define-private (is-lead-curator (gallery-id uint))
    (match (map-get? art-galleries { gallery-id: gallery-id })
        gallery-details (is-eq tx-sender (get curator gallery-details))
        false
    )
)

(define-private (has-curator-rights (gallery-id uint) (collaborator principal) (required-role uint))
    (or 
        (is-lead-curator gallery-id)
        (match (map-get? curator-rights { gallery-id: gallery-id, collaborator: collaborator })
            rights-details (>= (get role-level rights-details) required-role)
            false
        )
    )
)

(define-private (is-gallery-closed (gallery-id uint))
    (match (map-get? art-galleries { gallery-id: gallery-id })
        gallery-details (get is-closed gallery-details)
        true
    )
)

(define-private (increment-visitor-count (gallery-id uint))
    (match (map-get? art-galleries { gallery-id: gallery-id })
        gallery-details 
        (map-set art-galleries 
            { gallery-id: gallery-id }
            (merge gallery-details { visitor-count: (+ (get visitor-count gallery-details) u1) })
        )
        false
    )
)

(define-private (add-gallery-to-collaborator (collaborator principal) (gallery-id uint))
    (let ((current-galleries (default-to { gallery-roster: (list) } (map-get? collaborator-galleries { collaborator: collaborator }))))
        (map-set collaborator-galleries
            { collaborator: collaborator }
            { gallery-roster: (unwrap-panic (as-max-len? (append (get gallery-roster current-galleries) gallery-id) u100)) }
        )
    )
)

;; Validation functions
(define-private (validate-piece-hash (piece-hash (buff 32)))
    (> (len piece-hash) u0)
)

(define-private (validate-description (description (string-ascii 256)))
    (> (len description) u0)
)

(define-private (validate-artwork-id (artwork-id (string-ascii 32)))
    (> (len artwork-id) u0)
)

(define-private (validate-collaborator (collaborator principal))
    (not (is-eq collaborator tx-sender))
)

;; Public functions

;; Create a new art gallery
(define-public (open-gallery (title (string-ascii 64)))
    (let ((gallery-id (var-get next-gallery-id)))
        (asserts! (not (var-get platform-frozen)) ERR_FORBIDDEN)
        (asserts! (> (len title) u0) ERR_BAD_REQUEST)
        
        (map-set art-galleries
            { gallery-id: gallery-id }
            {
                curator: tx-sender,
                title: title,
                opened-at: block-height,
                is-closed: false,
                visitor-count: u0
            }
        )
        
        (add-gallery-to-collaborator tx-sender gallery-id)
        (var-set next-gallery-id (+ gallery-id u1))
        
        (ok gallery-id)
    )
)

;; Add artwork to gallery
(define-public (exhibit-artwork 
    (gallery-id uint) 
    (artwork-id (string-ascii 32)) 
    (piece-hash (buff 32))
    (description (string-ascii 256))
    (rarity-tier uint)
)
    (begin
        (asserts! (not (var-get platform-frozen)) ERR_FORBIDDEN)
        (asserts! (has-curator-rights gallery-id tx-sender ROLE_CONTRIBUTOR) ERR_NO_RIGHTS)
        (asserts! (not (is-gallery-closed gallery-id)) ERR_GALLERY_CLOSED)
        (asserts! (validate-artwork-id artwork-id) ERR_BAD_REQUEST)
        (asserts! (validate-piece-hash piece-hash) ERR_BAD_REQUEST)
        (asserts! (validate-description description) ERR_BAD_REQUEST)
        (asserts! (<= rarity-tier u3) ERR_BAD_REQUEST)
        
        (asserts! (is-none (map-get? gallery-artworks { gallery-id: gallery-id, artwork-id: artwork-id })) ERR_ARTWORK_DUPLICATE)
        
        (map-set gallery-artworks
            { gallery-id: gallery-id, artwork-id: artwork-id }
            {
                piece-hash: piece-hash,
                description: description,
                minted-at: block-height,
                last-viewed: block-height,
                rarity-tier: rarity-tier
            }
        )
        
        (increment-visitor-count gallery-id)
        (ok true)
    )
)

;; View artwork in gallery
(define-public (view-artwork (gallery-id uint) (artwork-id (string-ascii 32)))
    (begin
        (asserts! (not (var-get platform-frozen)) ERR_FORBIDDEN)
        (asserts! (has-curator-rights gallery-id tx-sender ROLE_VIEWER) ERR_NO_RIGHTS)
        (asserts! (not (is-gallery-closed gallery-id)) ERR_GALLERY_CLOSED)
        (asserts! (validate-artwork-id artwork-id) ERR_BAD_REQUEST)
        
        (match (map-get? gallery-artworks { gallery-id: gallery-id, artwork-id: artwork-id })
            artwork-details
            (begin
                (map-set gallery-artworks
                    { gallery-id: gallery-id, artwork-id: artwork-id }
                    (merge artwork-details { last-viewed: block-height })
                )
                (increment-visitor-count gallery-id)
                (ok artwork-details)
            )
            ERR_ARTWORK_MISSING
        )
    )
)

;; Update artwork description
(define-public (revise-description 
    (gallery-id uint) 
    (artwork-id (string-ascii 32))
    (new-description (string-ascii 256))
)
    (begin
        (asserts! (not (var-get platform-frozen)) ERR_FORBIDDEN)
        (asserts! (has-curator-rights gallery-id tx-sender ROLE_CONTRIBUTOR) ERR_NO_RIGHTS)
        (asserts! (not (is-gallery-closed gallery-id)) ERR_GALLERY_CLOSED)
        (asserts! (validate-artwork-id artwork-id) ERR_BAD_REQUEST)
        (asserts! (validate-description new-description) ERR_BAD_REQUEST)
        
        (match (map-get? gallery-artworks { gallery-id: gallery-id, artwork-id: artwork-id })
            artwork-details
            (begin
                (map-set gallery-artworks
                    { gallery-id: gallery-id, artwork-id: artwork-id }
                    (merge artwork-details { 
                        description: new-description,
                        last-viewed: block-height 
                    })
                )
                (ok true)
            )
            ERR_ARTWORK_MISSING
        )
    )
)

;; Remove artwork from gallery
(define-public (remove-artwork (gallery-id uint) (artwork-id (string-ascii 32)))
    (begin
        (asserts! (not (var-get platform-frozen)) ERR_FORBIDDEN)
        (asserts! (has-curator-rights gallery-id tx-sender ROLE_CURATOR) ERR_NO_RIGHTS)
        (asserts! (not (is-gallery-closed gallery-id)) ERR_GALLERY_CLOSED)
        (asserts! (validate-artwork-id artwork-id) ERR_BAD_REQUEST)
        
        (asserts! (is-some (map-get? gallery-artworks { gallery-id: gallery-id, artwork-id: artwork-id })) ERR_ARTWORK_MISSING)
        
        (map-delete gallery-artworks { gallery-id: gallery-id, artwork-id: artwork-id })
        (ok true)
    )
)

;; Appoint collaborator with role
(define-public (appoint-collaborator 
    (gallery-id uint) 
    (collaborator principal) 
    (role-level uint)
)
    (begin
        (asserts! (not (var-get platform-frozen)) ERR_FORBIDDEN)
        (asserts! (is-lead-curator gallery-id) ERR_NO_RIGHTS)
        (asserts! (<= role-level ROLE_CURATOR) ERR_BAD_REQUEST)
        (asserts! (validate-collaborator collaborator) ERR_BAD_REQUEST)
        
        (map-set curator-rights
            { gallery-id: gallery-id, collaborator: collaborator }
            {
                role-level: role-level,
                appointed-at: block-height,
                appointed-by: tx-sender
            }
        )
        
        (add-gallery-to-collaborator collaborator gallery-id)
        (ok true)
    )
)

;; Remove collaborator access
(define-public (dismiss-collaborator (gallery-id uint) (collaborator principal))
    (begin
        (asserts! (not (var-get platform-frozen)) ERR_FORBIDDEN)
        (asserts! (is-lead-curator gallery-id) ERR_NO_RIGHTS)
        (asserts! (validate-collaborator collaborator) ERR_BAD_REQUEST)
        
        (map-delete curator-rights { gallery-id: gallery-id, collaborator: collaborator })
        (ok true)
    )
)

;; Close/open gallery
(define-public (toggle-gallery-status (gallery-id uint) (closed bool))
    (begin
        (asserts! (not (var-get platform-frozen)) ERR_FORBIDDEN)
        (asserts! (has-curator-rights gallery-id tx-sender ROLE_CURATOR) ERR_NO_RIGHTS)
        
        (match (map-get? art-galleries { gallery-id: gallery-id })
            gallery-details
            (begin
                (map-set art-galleries
                    { gallery-id: gallery-id }
                    (merge gallery-details { is-closed: closed })
                )
                (ok true)
            )
            ERR_GALLERY_MISSING
        )
    )
)

;; Transfer gallery ownership
(define-public (handover-curation (gallery-id uint) (new-curator principal))
    (begin
        (asserts! (not (var-get platform-frozen)) ERR_FORBIDDEN)
        (asserts! (is-lead-curator gallery-id) ERR_NO_RIGHTS)
        (asserts! (not (is-eq new-curator tx-sender)) ERR_BAD_REQUEST)
        
        (match (map-get? art-galleries { gallery-id: gallery-id })
            gallery-details
            (begin
                (map-set art-galleries
                    { gallery-id: gallery-id }
                    (merge gallery-details { curator: new-curator })
                )
                (add-gallery-to-collaborator new-curator gallery-id)
                (ok true)
            )
            ERR_GALLERY_MISSING
        )
    )
)

;; Emergency platform freeze (curator only)
(define-public (freeze-platform (frozen bool))
    (begin
        (asserts! (is-platform-curator) ERR_FORBIDDEN)
        (var-set platform-frozen frozen)
        (ok true)
    )
)

;; Read-only functions

(define-read-only (get-gallery-details (gallery-id uint))
    (map-get? art-galleries { gallery-id: gallery-id })
)

(define-read-only (get-collaborator-role (gallery-id uint) (collaborator principal))
    (map-get? curator-rights { gallery-id: gallery-id, collaborator: collaborator })
)

(define-read-only (get-collaborator-galleries (collaborator principal))
    (map-get? collaborator-galleries { collaborator: collaborator })
)

(define-read-only (artwork-exists (gallery-id uint) (artwork-id (string-ascii 32)))
    (is-some (map-get? gallery-artworks { gallery-id: gallery-id, artwork-id: artwork-id }))
)

(define-read-only (get-next-gallery-id)
    (var-get next-gallery-id)
)

(define-read-only (is-platform-frozen)
    (var-get platform-frozen)
)