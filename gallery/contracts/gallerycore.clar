;; Digital Art Gallery - NFT Exhibition & Sales Platform
;; Enables artists to showcase and sell digital artwork with commission tracking

(define-constant GALLERY_CURATOR tx-sender)
(define-constant ERR_UNAUTHORIZED (err u1001))
(define-constant ERR_ARTWORK_NOT_FOUND (err u1002))
(define-constant ERR_DUPLICATE_ARTWORK (err u1003))
(define-constant ERR_INSUFFICIENT_BALANCE (err u1004))
(define-constant ERR_INVALID_PRICE (err u1005))
(define-constant ERR_SELF_PURCHASE_BLOCKED (err u1006))
(define-constant ERR_ARTIST_MISMATCH (err u1007))
(define-constant ERR_INVALID_INPUT (err u1008))
(define-constant ERR_OFFER_EXPIRED (err u1009))
(define-constant ERR_OFFER_INACTIVE (err u1010))

;; Artwork exhibition records
(define-map gallery-artworks uint {
    nft-contract: principal,
    artwork-id: uint,
    artist-address: principal,
    sale-price: uint,
    is-available: bool,
    exhibition-block: uint
})

;; Collector purchase offers
(define-map purchase-offers { artwork-id: uint, collector: principal } {
    offer-price: uint,
    expiration-block: uint,
    is-active: bool
})

;; Artist performance metrics
(define-map artist-metrics principal {
    artworks-sold: uint,
    total-revenue: uint,
    active-exhibitions: uint
})

;; Gallery configuration
(define-data-var commission-rate uint u300) ;; 3% in basis points
(define-data-var next-artwork-id uint u1)
(define-data-var total-gallery-volume uint u0)

;; Enhanced validation and security checks
(define-public (exhibit-artwork (nft-contract <nft-interface>) (artwork-id uint) (sale-price uint))
    (let ((exhibition-id (var-get next-artwork-id))
          (artist tx-sender)
          (contract-principal (contract-of nft-contract)))
        
        ;; Comprehensive input validation
        (asserts! (> sale-price u0) ERR_INVALID_PRICE)
        (asserts! (<= sale-price u5000000000) ERR_INVALID_PRICE)
        (asserts! (<= artwork-id u4294967295) ERR_INVALID_INPUT)
        (asserts! (not (is-some (map-get? gallery-artworks exhibition-id))) ERR_DUPLICATE_ARTWORK)
        
        ;; Verify artist ownership of artwork
        (asserts! (is-some (unwrap-panic (contract-call? nft-contract get-owner artwork-id))) ERR_ARTIST_MISMATCH)
        
        ;; Create exhibition record
        (map-set gallery-artworks exhibition-id {
            nft-contract: contract-principal,
            artwork-id: artwork-id,
            artist-address: artist,
            sale-price: sale-price,
            is-available: true,
            exhibition-block: stacks-block-height
        })
        
        ;; Update artist metrics
        (let ((artist-record (default-to { artworks-sold: u0, total-revenue: u0, active-exhibitions: u0 }
                                          (map-get? artist-metrics artist))))
            (map-set artist-metrics artist
                (merge artist-record { active-exhibitions: (+ (get active-exhibitions artist-record) u1) }))
        )
        
        (var-set next-artwork-id (+ exhibition-id u1))
        (ok exhibition-id)
    ))

(define-public (purchase-artwork (exhibition-id uint))
    (let ((artwork (unwrap! (map-get? gallery-artworks exhibition-id) ERR_ARTWORK_NOT_FOUND))
          (buyer tx-sender)
          (amount (get sale-price artwork))
          (artist (get artist-address artwork))
          (commission (/ (* amount (var-get commission-rate)) u10000))
          (artist-payout (- amount commission)))
        
        (asserts! (get is-available artwork) ERR_ARTWORK_NOT_FOUND)
        (asserts! (not (is-eq buyer artist)) ERR_SELF_PURCHASE_BLOCKED)
        
        ;; Execute payment with commission split
        (try! (stx-transfer? artist-payout buyer artist))
        (try! (stx-transfer? commission buyer GALLERY_CURATOR))
        
        ;; Update artwork status
        (map-set gallery-artworks exhibition-id (merge artwork { is-available: false }))
        
        ;; Update metrics
        (let ((artist-record (default-to { artworks-sold: u0, total-revenue: u0, active-exhibitions: u0 }
                                          (map-get? artist-metrics artist)))
              (buyer-record (default-to { artworks-sold: u0, total-revenue: u0, active-exhibitions: u0 }
                                        (map-get? artist-metrics buyer))))
            (map-set artist-metrics artist
                (merge artist-record {
                    artworks-sold: (+ (get artworks-sold artist-record) u1),
                    total-revenue: (+ (get total-revenue artist-record) amount),
                    active-exhibitions: (- (get active-exhibitions artist-record) u1)
                }))
            (map-set artist-metrics buyer
                (merge buyer-record {
                    total-revenue: (+ (get total-revenue buyer-record) amount)
                }))
        )
        
        (var-set total-gallery-volume (+ (var-get total-gallery-volume) amount))
        (ok true)
    ))

(define-public (place-purchase-offer (exhibition-id uint) (offer-price uint) (validity-blocks uint))
    (let ((artwork (unwrap! (map-get? gallery-artworks exhibition-id) ERR_ARTWORK_NOT_FOUND))
          (collector tx-sender))
        
        (asserts! (> offer-price u0) ERR_INVALID_PRICE)
        (asserts! (<= offer-price u5000000000) ERR_INVALID_PRICE)
        (asserts! (> validity-blocks u0) ERR_INVALID_INPUT)
        (asserts! (<= validity-blocks u288000) ERR_INVALID_INPUT)
        
        (let ((expiration (+ stacks-block-height validity-blocks)))
            (asserts! (get is-available artwork) ERR_ARTWORK_NOT_FOUND)
            (asserts! (not (is-eq collector (get artist-address artwork))) ERR_SELF_PURCHASE_BLOCKED)
            
            ;; Lock offer amount in escrow
            (try! (stx-transfer? offer-price collector (as-contract tx-sender)))
            
            ;; Record offer
            (map-set purchase-offers { artwork-id: exhibition-id, collector: collector } {
                offer-price: offer-price,
                expiration-block: expiration,
                is-active: true
            })
            
            (ok true)
        )
    ))

(define-public (accept-purchase-offer (exhibition-id uint) (collector principal))
    (let ((artwork (unwrap! (map-get? gallery-artworks exhibition-id) ERR_ARTWORK_NOT_FOUND))
          (artist tx-sender)
          (offer-key { artwork-id: exhibition-id, collector: collector }))
        
        (asserts! (> exhibition-id u0) ERR_INVALID_INPUT)
        (asserts! (<= exhibition-id (var-get next-artwork-id)) ERR_INVALID_INPUT)
        
        (let ((offer (unwrap! (map-get? purchase-offers offer-key) ERR_ARTWORK_NOT_FOUND))
              (amount (get offer-price offer))
              (commission (/ (* amount (var-get commission-rate)) u10000))
              (artist-payout (- amount commission)))
            
            (asserts! (is-eq artist (get artist-address artwork)) ERR_UNAUTHORIZED)
            (asserts! (get is-available artwork) ERR_ARTWORK_NOT_FOUND)
            (asserts! (get is-active offer) ERR_OFFER_INACTIVE)
            (asserts! (<= stacks-block-height (get expiration-block offer)) ERR_OFFER_EXPIRED)
            
            ;; Release from escrow
            (try! (as-contract (stx-transfer? artist-payout tx-sender artist)))
            (try! (as-contract (stx-transfer? commission tx-sender GALLERY_CURATOR)))
            
            ;; Update records
            (map-set gallery-artworks exhibition-id (merge artwork { is-available: false }))
            (map-set purchase-offers offer-key (merge offer { is-active: false }))
            
            (var-set total-gallery-volume (+ (var-get total-gallery-volume) amount))
            (ok true)
        )
    ))

(define-public (withdraw-artwork (exhibition-id uint))
    (let ((artwork (unwrap! (map-get? gallery-artworks exhibition-id) ERR_ARTWORK_NOT_FOUND)))
        (asserts! (is-eq tx-sender (get artist-address artwork)) ERR_UNAUTHORIZED)
        (asserts! (get is-available artwork) ERR_ARTWORK_NOT_FOUND)
        
        (map-set gallery-artworks exhibition-id (merge artwork { is-available: false }))
        (ok true)
    ))

(define-public (reclaim-expired-offer (exhibition-id uint))
    (let ((offer-key { artwork-id: exhibition-id, collector: tx-sender }))
        (asserts! (> exhibition-id u0) ERR_INVALID_INPUT)
        (asserts! (<= exhibition-id (var-get next-artwork-id)) ERR_INVALID_INPUT)
        
        (let ((offer (unwrap! (map-get? purchase-offers offer-key) ERR_ARTWORK_NOT_FOUND)))
            (asserts! (get is-active offer) ERR_OFFER_INACTIVE)
            (asserts! (> stacks-block-height (get expiration-block offer)) ERR_UNAUTHORIZED)
            
            (try! (as-contract (stx-transfer? (get offer-price offer) tx-sender tx-sender)))
            (map-set purchase-offers offer-key (merge offer { is-active: false }))
            (ok (get offer-price offer))
        )
    ))

(define-public (update-commission-rate (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender GALLERY_CURATOR) ERR_UNAUTHORIZED)
        (asserts! (<= new-rate u1000) ERR_INVALID_PRICE)
        (var-set commission-rate new-rate)
        (ok new-rate)
    ))

;; Read-only functions
(define-read-only (get-artwork-details (exhibition-id uint))
    (map-get? gallery-artworks exhibition-id))

(define-read-only (get-purchase-offer (exhibition-id uint) (collector principal))
    (map-get? purchase-offers { artwork-id: exhibition-id, collector: collector }))

(define-read-only (get-artist-performance (artist principal))
    (map-get? artist-metrics artist))

(define-read-only (get-commission-rate)
    (var-get commission-rate))

(define-read-only (get-gallery-volume)
    (var-get total-gallery-volume))

(define-read-only (calculate-commission (price uint))
    (let ((commission (/ (* price (var-get commission-rate)) u10000)))
        {
            commission-amount: commission,
            artist-payout: (- price commission)
        }
    ))

;; NFT interface trait
(define-trait nft-interface
    (
        (get-owner (uint) (response (optional principal) uint))
        (transfer (uint principal principal) (response bool uint))
    ))
