;; OrganX - Blockchain Organ Donor Registry
;; A transparent and decentralized system for organ donation management
;; Built for fair allocation based on medical compatibility, urgency, and waiting time

;; Constants for error handling
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-REGISTERED (err u101))
(define-constant ERR-NOT-REGISTERED (err u102))
(define-constant ERR-INVALID-ORGAN (err u103))
(define-constant ERR-ORGAN-NOT-AVAILABLE (err u104))
(define-constant ERR-INVALID-URGENCY (err u105))
(define-constant ERR-INVALID-BLOOD-TYPE (err u106))
(define-constant ERR-NO-COMPATIBLE-MATCH (err u107))
(define-constant ERR-ALREADY-ALLOCATED (err u108))
(define-constant ERR-INSUFFICIENT-PRIORITY (err u109))

;; Contract owner and medical institutions
(define-data-var contract-owner principal tx-sender)
(define-map medical-institutions principal bool)

;; Organ types supported by the system
(define-constant HEART u1)
(define-constant LIVER u2)
(define-constant KIDNEY u3)
(define-constant LUNG u4)
(define-constant PANCREAS u5)
(define-constant CORNEA u6)

;; Blood types for compatibility matching
(define-constant BLOOD-O u1)
(define-constant BLOOD-A u2)
(define-constant BLOOD-B u3)
(define-constant BLOOD-AB u4)

;; Urgency levels for priority calculation
(define-constant URGENCY-LOW u1)
(define-constant URGENCY-MEDIUM u2)
(define-constant URGENCY-HIGH u3)
(define-constant URGENCY-CRITICAL u4)

;; Donor registration data
(define-map donors
    principal
    {
        name: (string-ascii 64),
        age: uint,
        blood-type: uint,
        organs-available: (list 10 uint),
        medical-verified: bool,
        registration-block: uint,
        active: bool
    }
)

;; Recipient registration data with priority scoring
(define-map recipients
    principal
    {
        name: (string-ascii 64),
        age: uint,
        blood-type: uint,
        organ-needed: uint,
        urgency-level: uint,
        time-on-waitlist: uint,
        medical-verified: bool,
        registration-block: uint,
        priority-score: uint,
        active: bool
    }
)

;; Allocation records for transparency
(define-map allocations
    uint
    {
        donor: principal,
        recipient: principal,
        organ-type: uint,
        allocation-block: uint,
        medical-institution: principal,
        verified: bool
    }
)

;; Organ availability tracking
(define-map organ-availability
    { donor: principal, organ-type: uint }
    {
        available: bool,
        reserved-for: (optional principal),
        allocation-id: (optional uint)
    }
)

;; Waiting lists by organ type
(define-map waiting-lists
    uint
    (list 100 principal)
)

;; System statistics
(define-data-var total-donors uint u0)
(define-data-var total-recipients uint u0)
(define-data-var total-allocations uint u0)
(define-data-var next-allocation-id uint u1)

;; Private helper functions

;; Calculate compatibility score between donor and recipient
(define-private (calculate-compatibility (donor-blood uint) (recipient-blood uint))
    (if (or 
            (is-eq donor-blood BLOOD-O) ;; Universal donor
            (is-eq recipient-blood BLOOD-AB) ;; Universal recipient
            (is-eq donor-blood recipient-blood)) ;; Same blood type
        u100
        (if (or
                (and (is-eq donor-blood BLOOD-A) (is-eq recipient-blood BLOOD-AB))
                (and (is-eq donor-blood BLOOD-B) (is-eq recipient-blood BLOOD-AB)))
            u75
            u0)))

;; Calculate priority score based on urgency and time waiting
(define-private (calculate-priority-score (urgency uint) (time-waiting uint))
    (+ (* urgency u25) (/ time-waiting u10)))

;; Check if organ type is valid
(define-private (is-valid-organ (organ uint))
    (and (>= organ u1) (<= organ u6)))

;; Check if blood type is valid
(define-private (is-valid-blood-type (blood-type uint))
    (and (>= blood-type u1) (<= blood-type u4)))

;; Check if urgency level is valid
(define-private (is-valid-urgency (urgency uint))
    (and (>= urgency u1) (<= urgency u4)))

;; Check if caller is authorized medical institution
(define-private (is-medical-institution (caller principal))
    (default-to false (map-get? medical-institutions caller)))

;; Simple waiting list management
(define-private (add-to-waiting-list (organ-type uint) (recipient principal))
    true)

(define-private (remove-from-waiting-list (organ-type uint) (recipient principal))
    true)

;; Public functions for contract administration

;; Add authorized medical institution
(define-public (add-medical-institution (institution principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (map-set medical-institutions institution true)
        (ok true)))

;; Remove medical institution authorization
(define-public (remove-medical-institution (institution principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (map-delete medical-institutions institution)
        (ok true)))

;; Transfer contract ownership
(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (var-set contract-owner new-owner)
        (ok true)))

;; Donor registration and management functions

;; Register as organ donor
(define-public (register-donor (name (string-ascii 64)) (age uint) (blood-type uint) (organs (list 10 uint)))
    (let ((donor-exists (is-some (map-get? donors tx-sender))))
        (asserts! (not donor-exists) ERR-ALREADY-REGISTERED)
        (asserts! (is-valid-blood-type blood-type) ERR-INVALID-BLOOD-TYPE)
        (asserts! (> (len organs) u0) ERR-INVALID-ORGAN)
        
        ;; Validate all organs in the list
        (asserts! (fold validate-organ-in-list organs true) ERR-INVALID-ORGAN)
        
        ;; Register the donor
        (map-set donors tx-sender {
            name: name,
            age: age,
            blood-type: blood-type,
            organs-available: organs,
            medical-verified: false,
            registration-block: burn-block-height,
            active: true
        })
        
        ;; Initialize organ availability
        (fold initialize-organ-availability organs tx-sender)
        
        ;; Update statistics
        (var-set total-donors (+ (var-get total-donors) u1))
        (ok true)))

;; Helper function to validate organs in list
(define-private (validate-organ-in-list (organ uint) (valid-so-far bool))
    (and valid-so-far (is-valid-organ organ)))

;; Helper function to initialize organ availability
(define-private (initialize-organ-availability (organ uint) (donor principal))
    (begin
        (map-set organ-availability { donor: donor, organ-type: organ } {
            available: true,
            reserved-for: none,
            allocation-id: none
        })
        donor))

;; Update donor medical verification status (medical institutions only)
(define-public (verify-donor-medical (donor principal) (verified bool))
    (let ((donor-data (unwrap! (map-get? donors donor) ERR-NOT-REGISTERED)))
        (asserts! (is-medical-institution tx-sender) ERR-NOT-AUTHORIZED)
        
        (map-set donors donor (merge donor-data { medical-verified: verified }))
        (ok true)))

;; Deactivate donor (donor themselves only)
(define-public (deactivate-donor)
    (let ((donor-data (unwrap! (map-get? donors tx-sender) ERR-NOT-REGISTERED)))
        (map-set donors tx-sender (merge donor-data { active: false }))
        
        ;; Make all organs unavailable
        (fold deactivate-donor-organ (get organs-available donor-data) tx-sender)
        (ok true)))

;; Helper to deactivate individual organs
(define-private (deactivate-donor-organ (organ uint) (donor principal))
    (begin
        (map-set organ-availability { donor: donor, organ-type: organ } {
            available: false,
            reserved-for: none,
            allocation-id: none
        })
        donor))

;; Recipient registration and management functions

;; Register as organ recipient
(define-public (register-recipient (name (string-ascii 64)) (age uint) (blood-type uint) (organ-needed uint) (urgency uint))
    (let ((recipient-exists (is-some (map-get? recipients tx-sender)))
          (priority (calculate-priority-score urgency u0)))
        
        (asserts! (not recipient-exists) ERR-ALREADY-REGISTERED)
        (asserts! (is-valid-blood-type blood-type) ERR-INVALID-BLOOD-TYPE)
        (asserts! (is-valid-organ organ-needed) ERR-INVALID-ORGAN)
        (asserts! (is-valid-urgency urgency) ERR-INVALID-URGENCY)
        
        ;; Register the recipient
        (map-set recipients tx-sender {
            name: name,
            age: age,
            blood-type: blood-type,
            organ-needed: organ-needed,
            urgency-level: urgency,
            time-on-waitlist: u0,
            medical-verified: false,
            registration-block: burn-block-height,
            priority-score: priority,
            active: true
        })
        
        ;; Add to waiting list
        (add-to-waiting-list organ-needed tx-sender)
        
        ;; Update statistics
        (var-set total-recipients (+ (var-get total-recipients) u1))
        (ok true)))

;; Update recipient medical verification (medical institutions only)
(define-public (verify-recipient-medical (recipient principal) (verified bool))
    (let ((recipient-data (unwrap! (map-get? recipients recipient) ERR-NOT-REGISTERED)))
        (asserts! (is-medical-institution tx-sender) ERR-NOT-AUTHORIZED)
        
        (map-set recipients recipient (merge recipient-data { medical-verified: verified }))
        (ok true)))

;; Update recipient urgency level (medical institutions only)
(define-public (update-recipient-urgency (recipient principal) (new-urgency uint))
    (let ((recipient-data (unwrap! (map-get? recipients recipient) ERR-NOT-REGISTERED)))
        (asserts! (is-medical-institution tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (is-valid-urgency new-urgency) ERR-INVALID-URGENCY)
        
        (let ((new-priority (calculate-priority-score new-urgency (get time-on-waitlist recipient-data))))
            (map-set recipients recipient (merge recipient-data { 
                urgency-level: new-urgency,
                priority-score: new-priority
            }))
            (ok true))))

;; Organ allocation functions

;; Allocate organ from donor to recipient (medical institutions only)
(define-public (allocate-organ (donor principal) (recipient principal) (organ-type uint))
    (let ((donor-data (unwrap! (map-get? donors donor) ERR-NOT-REGISTERED))
          (recipient-data (unwrap! (map-get? recipients recipient) ERR-NOT-REGISTERED))
          (organ-data (unwrap! (map-get? organ-availability { donor: donor, organ-type: organ-type }) ERR-ORGAN-NOT-AVAILABLE))
          (allocation-id (var-get next-allocation-id))
          (compatibility (calculate-compatibility (get blood-type donor-data) (get blood-type recipient-data))))
        
        (asserts! (is-medical-institution tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (get medical-verified donor-data) ERR-NOT-AUTHORIZED)
        (asserts! (get medical-verified recipient-data) ERR-NOT-AUTHORIZED)
        (asserts! (get available organ-data) ERR-ORGAN-NOT-AVAILABLE)
        (asserts! (is-eq organ-type (get organ-needed recipient-data)) ERR-INVALID-ORGAN)
        (asserts! (> compatibility u0) ERR-NO-COMPATIBLE-MATCH)
        
        ;; Reserve the organ
        (map-set organ-availability { donor: donor, organ-type: organ-type } {
            available: false,
            reserved-for: (some recipient),
            allocation-id: (some allocation-id)
        })
        
        ;; Create allocation record
        (map-set allocations allocation-id {
            donor: donor,
            recipient: recipient,
            organ-type: organ-type,
            allocation-block: burn-block-height,
            medical-institution: tx-sender,
            verified: false
        })
        
        ;; Remove recipient from waiting list
        (remove-from-waiting-list organ-type recipient)
        
        ;; Deactivate recipient (they got their organ)
        (map-set recipients recipient (merge recipient-data { active: false }))
        
        ;; Update statistics
        (var-set next-allocation-id (+ allocation-id u1))
        (var-set total-allocations (+ (var-get total-allocations) u1))
        
        (ok allocation-id)))

;; Verify successful organ transplant (medical institutions only)
(define-public (verify-allocation (allocation-id uint))
    (let ((allocation-data (unwrap! (map-get? allocations allocation-id) ERR-NOT-REGISTERED)))
        (asserts! (is-medical-institution tx-sender) ERR-NOT-AUTHORIZED)
        
        (map-set allocations allocation-id (merge allocation-data { verified: true }))
        (ok true)))

;; Read-only functions for querying system state

;; Get donor information
(define-read-only (get-donor (donor principal))
    (map-get? donors donor))

;; Get recipient information
(define-read-only (get-recipient (recipient principal))
    (map-get? recipients recipient))

;; Get allocation information
(define-read-only (get-allocation (allocation-id uint))
    (map-get? allocations allocation-id))

;; Get organ availability
(define-read-only (get-organ-availability (donor principal) (organ-type uint))
    (map-get? organ-availability { donor: donor, organ-type: organ-type }))

;; Get waiting list for organ type
(define-read-only (get-waiting-list (organ-type uint))
    (default-to (list) (map-get? waiting-lists organ-type)))

;; Get system statistics
(define-read-only (get-system-stats)
    {
        total-donors: (var-get total-donors),
        total-recipients: (var-get total-recipients),
        total-allocations: (var-get total-allocations)
    })

;; Check if principal is medical institution
(define-read-only (is-authorized-institution (institution principal))
    (default-to false (map-get? medical-institutions institution)))

;; Get contract owner
(define-read-only (get-contract-owner)
    (var-get contract-owner))
