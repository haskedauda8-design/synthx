;; SynthX - Tokenized Synthetic Data Generation and Rewards System
;; A decentralized platform for rewarding high-quality synthetic dataset generation

;; ===========================================
;; ERROR CONSTANTS
;; ===========================================

(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-DATASET (err u101))
(define-constant ERR-DATASET-EXISTS (err u102))
(define-constant ERR-DATASET-NOT-FOUND (err u103))
(define-constant ERR-INSUFFICIENT-STAKE (err u104))
(define-constant ERR-INVALID-QUALITY-SCORE (err u105))
(define-constant ERR-ALREADY-VOTED (err u106))
(define-constant ERR-INVALID-VOTE (err u107))
(define-constant ERR-REWARD-ALREADY-CLAIMED (err u108))
(define-constant ERR-NO-REWARD-AVAILABLE (err u109))
(define-constant ERR-TRANSFER-FAILED (err u110))
(define-constant ERR-INVALID-AMOUNT (err u111))
(define-constant ERR-VOTING-PERIOD-ENDED (err u112))
(define-constant ERR-VOTING-PERIOD-ACTIVE (err u113))

;; ===========================================
;; SYSTEM CONSTANTS
;; ===========================================

(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-STAKE-AMOUNT u1000000) ;; 1 STX in microSTX
(define-constant VOTING-PERIOD-BLOCKS u144) ;; ~24 hours at 10min blocks
(define-constant REWARD-POOL-PERCENTAGE u10) ;; 10% of stakes go to reward pool
(define-constant MIN-QUALITY-SCORE u0)
(define-constant MAX-QUALITY-SCORE u100)
(define-constant DATASET-ID-PREFIX "SYNTHX-")

;; ===========================================
;; DATA VARIABLES
;; ===========================================

(define-data-var next-dataset-id uint u1)
(define-data-var total-reward-pool uint u0)
(define-data-var platform-fee-rate uint u5) ;; 5% platform fee
(define-data-var min-validators uint u3) ;; Minimum validators for dataset approval

;; ===========================================
;; DATA MAPS
;; ===========================================

;; Dataset information storage
(define-map datasets 
  { dataset-id: uint }
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    data-hash: (string-ascii 64),
    stake-amount: uint,
    creation-block: uint,
    voting-end-block: uint,
    total-votes: uint,
    quality-score: uint,
    reward-claimed: bool,
    approved: bool,
    active: bool
  }
)

;; User stakes for each dataset
(define-map user-stakes
  { user: principal, dataset-id: uint }
  { amount: uint, block-height: uint }
)

;; Quality votes from validators
(define-map quality-votes
  { voter: principal, dataset-id: uint }
  { score: uint, vote-weight: uint, block-height: uint }
)

;; User reputation scores
(define-map user-reputation
  { user: principal }
  { 
    total-datasets-created: uint,
    successful-datasets: uint,
    total-rewards-earned: uint,
    validator-score: uint,
    reputation-points: uint
  }
)

;; Reward calculations per dataset
(define-map dataset-rewards
  { dataset-id: uint }
  {
    base-reward: uint,
    quality-bonus: uint,
    total-reward: uint,
    distributed: bool
  }
)

;; Validator registrations
(define-map registered-validators
  { validator: principal }
  {
    registration-block: uint,
    total-validations: uint,
    accuracy-score: uint,
    active: bool
  }
)

;; Platform statistics
(define-map platform-stats
  { stat-type: (string-ascii 20) }
  { value: uint }
)

;; ===========================================
;; PRIVATE HELPER FUNCTIONS
;; ===========================================

;; Calculate reputation points based on performance
(define-private (calculate-reputation-points (successful uint) (total uint))
  (if (> total u0)
    (/ (* successful u100) total)
    u0
  )
)

;; Calculate quality-based reward multiplier
(define-private (calculate-quality-multiplier (score uint))
  (if (>= score u80)
    u150  ;; 1.5x multiplier for high quality
    (if (>= score u60)
      u125  ;; 1.25x multiplier for good quality
      (if (>= score u40)
        u100  ;; 1x multiplier for acceptable quality
        u75   ;; 0.75x multiplier for low quality
      )
    )
  )
)

;; Calculate final reward amount
(define-private (calculate-final-reward (base-amount uint) (quality-score uint))
  (let (
    (multiplier (calculate-quality-multiplier quality-score))
    (reward-amount (/ (* base-amount multiplier) u100))
  )
    reward-amount
  )
)

;; Update user reputation after dataset completion
(define-private (update-user-reputation (user principal) (dataset-successful bool) (reward-amount uint))
  (let (
    (current-rep (default-to 
      { total-datasets-created: u0, successful-datasets: u0, total-rewards-earned: u0, 
        validator-score: u0, reputation-points: u0 }
      (map-get? user-reputation { user: user })
    ))
    (new-total (+ (get total-datasets-created current-rep) u1))
    (new-successful (if dataset-successful 
                     (+ (get successful-datasets current-rep) u1)
                     (get successful-datasets current-rep)))
    (new-rewards (+ (get total-rewards-earned current-rep) reward-amount))
    (new-rep-points (calculate-reputation-points new-successful new-total))
  )
    (map-set user-reputation
      { user: user }
      {
        total-datasets-created: new-total,
        successful-datasets: new-successful,
        total-rewards-earned: new-rewards,
        validator-score: (get validator-score current-rep),
        reputation-points: new-rep-points
      }
    )
  )
)

;; Validate dataset parameters
(define-private (validate-dataset-params (title (string-ascii 100)) (description (string-ascii 500)) 
                                        (data-hash (string-ascii 64)) (stake uint))
  (and 
    (> (len title) u0)
    (> (len description) u10)
    (is-eq (len data-hash) u64)
    (>= stake MIN-STAKE-AMOUNT)
  )
)

;; ===========================================
;; VALIDATOR FUNCTIONS
;; ===========================================

;; Register as a dataset validator
(define-public (register-validator)
  (let (
    (validator tx-sender)
    (current-block stacks-block-height)
  )
    (if (is-none (map-get? registered-validators { validator: validator }))
      (begin
        (map-set registered-validators
          { validator: validator }
          {
            registration-block: current-block,
            total-validations: u0,
            accuracy-score: u100,
            active: true
          }
        )
        (ok true)
      )
      (ok false) ;; Already registered
    )
  )
)

;; ===========================================
;; DATASET CREATION FUNCTIONS
;; ===========================================

;; Submit a new synthetic dataset for validation and rewards
(define-public (submit-dataset (title (string-ascii 100)) (description (string-ascii 500)) 
                              (data-hash (string-ascii 64)))
  (let (
    (creator tx-sender)
    (dataset-id (var-get next-dataset-id))
    (stake-amount MIN-STAKE-AMOUNT)
    (current-block stacks-block-height)
    (voting-end (+ current-block VOTING-PERIOD-BLOCKS))
  )
    ;; Validate input parameters
    (asserts! (validate-dataset-params title description data-hash stake-amount) ERR-INVALID-DATASET)
    
    ;; Transfer stake from creator
    (try! (stx-transfer? stake-amount creator (as-contract tx-sender)))
    
    ;; Store dataset information
    (map-set datasets
      { dataset-id: dataset-id }
      {
        creator: creator,
        title: title,
        description: description,
        data-hash: data-hash,
        stake-amount: stake-amount,
        creation-block: current-block,
        voting-end-block: voting-end,
        total-votes: u0,
        quality-score: u0,
        reward-claimed: false,
        approved: false,
        active: true
      }
    )
    
    ;; Record user stake
    (map-set user-stakes
      { user: creator, dataset-id: dataset-id }
      { amount: stake-amount, block-height: current-block }
    )
    
    ;; Update platform statistics
    (let (
      (total-datasets (default-to u0 (get value (map-get? platform-stats { stat-type: "total-datasets" }))))
    )
      (map-set platform-stats
        { stat-type: "total-datasets" }
        { value: (+ total-datasets u1) }
      )
    )
    
    ;; Increment dataset ID counter
    (var-set next-dataset-id (+ dataset-id u1))
    
    (ok dataset-id)
  )
)

;; ===========================================
;; VALIDATION AND VOTING FUNCTIONS
;; ===========================================

;; Submit quality vote for a dataset
(define-public (vote-quality (dataset-id uint) (quality-score uint))
  (let (
    (voter tx-sender)
    (current-block stacks-block-height)
    (dataset-info (unwrap! (map-get? datasets { dataset-id: dataset-id }) ERR-DATASET-NOT-FOUND))
    (validator-info (unwrap! (map-get? registered-validators { validator: voter }) ERR-NOT-AUTHORIZED))
  )
    ;; Validate inputs
    (asserts! (get active validator-info) ERR-NOT-AUTHORIZED)
    (asserts! (and (>= quality-score MIN-QUALITY-SCORE) (<= quality-score MAX-QUALITY-SCORE)) ERR-INVALID-QUALITY-SCORE)
    (asserts! (< current-block (get voting-end-block dataset-info)) ERR-VOTING-PERIOD-ENDED)
    (asserts! (get active dataset-info) ERR-INVALID-DATASET)
    
    ;; Check if validator already voted
    (asserts! (is-none (map-get? quality-votes { voter: voter, dataset-id: dataset-id })) ERR-ALREADY-VOTED)
    
    ;; Calculate vote weight based on validator reputation
    (let (
      (vote-weight u1) ;; Simple equal weight for now
      (current-votes (get total-votes dataset-info))
      (current-quality (get quality-score dataset-info))
      (new-total-votes (+ current-votes u1))
      (new-quality-score (/ (+ (* current-quality current-votes) quality-score) new-total-votes))
    )
      ;; Record the vote
      (map-set quality-votes
        { voter: voter, dataset-id: dataset-id }
        { score: quality-score, vote-weight: vote-weight, block-height: current-block }
      )
      
      ;; Update dataset with new quality score and vote count
      (map-set datasets
        { dataset-id: dataset-id }
        (merge dataset-info {
          total-votes: new-total-votes,
          quality-score: new-quality-score
        })
      )
      
      ;; Update validator statistics
      (map-set registered-validators
        { validator: voter }
        (merge validator-info {
          total-validations: (+ (get total-validations validator-info) u1)
        })
      )
      
      (ok true)
    )
  )
)

;; ===========================================
;; REWARD DISTRIBUTION FUNCTIONS
;; ===========================================

;; Finalize dataset evaluation and calculate rewards
(define-public (finalize-dataset (dataset-id uint))
  (let (
    (current-block stacks-block-height)
    (dataset-info (unwrap! (map-get? datasets { dataset-id: dataset-id }) ERR-DATASET-NOT-FOUND))
    (min-votes (var-get min-validators))
  )
    ;; Ensure voting period has ended
    (asserts! (>= current-block (get voting-end-block dataset-info)) ERR-VOTING-PERIOD-ACTIVE)
    (asserts! (get active dataset-info) ERR-INVALID-DATASET)
    (asserts! (>= (get total-votes dataset-info) min-votes) ERR-INSUFFICIENT-STAKE)
    
    ;; Calculate rewards based on quality score
    (let (
      (quality-score (get quality-score dataset-info))
      (stake-amount (get stake-amount dataset-info))
      (base-reward (/ (* stake-amount REWARD-POOL-PERCENTAGE) u100))
      (final-reward (calculate-final-reward base-reward quality-score))
      (dataset-approved (>= quality-score u50)) ;; Approve if quality >= 50%
    )
      ;; Update dataset status
      (map-set datasets
        { dataset-id: dataset-id }
        (merge dataset-info {
          approved: dataset-approved,
          active: false
        })
      )
      
      ;; Store reward information
      (map-set dataset-rewards
        { dataset-id: dataset-id }
        {
          base-reward: base-reward,
          quality-bonus: (- final-reward base-reward),
          total-reward: final-reward,
          distributed: false
        }
      )
      
      ;; Update creator reputation
      (update-user-reputation (get creator dataset-info) dataset-approved final-reward)
      
      (ok dataset-approved)
    )
  )
)

;; Claim rewards for approved dataset
(define-public (claim-reward (dataset-id uint))
  (let (
    (claimer tx-sender)
    (dataset-info (unwrap! (map-get? datasets { dataset-id: dataset-id }) ERR-DATASET-NOT-FOUND))
    (reward-info (unwrap! (map-get? dataset-rewards { dataset-id: dataset-id }) ERR-NO-REWARD-AVAILABLE))
  )
    ;; Validate claim eligibility
    (asserts! (is-eq claimer (get creator dataset-info)) ERR-NOT-AUTHORIZED)
    (asserts! (get approved dataset-info) ERR-INVALID-DATASET)
    (asserts! (not (get reward-claimed dataset-info)) ERR-REWARD-ALREADY-CLAIMED)
    (asserts! (not (get distributed reward-info)) ERR-REWARD-ALREADY-CLAIMED)
    
    ;; Transfer reward to creator
    (let (
      (reward-amount (get total-reward reward-info))
    )
      (try! (as-contract (stx-transfer? reward-amount tx-sender claimer)))
      
      ;; Mark reward as claimed
      (map-set datasets
        { dataset-id: dataset-id }
        (merge dataset-info { reward-claimed: true })
      )
      
      (map-set dataset-rewards
        { dataset-id: dataset-id }
        (merge reward-info { distributed: true })
      )
      
      ;; Update reward pool
      (var-set total-reward-pool (- (var-get total-reward-pool) reward-amount))
      
      (ok reward-amount)
    )
  )
)

;; ===========================================
;; ADMINISTRATION FUNCTIONS
;; ===========================================

;; Update platform settings (owner only)
(define-public (update-min-validators (new-min uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> new-min u0) ERR-INVALID-AMOUNT)
    (var-set min-validators new-min)
    (ok true)
  )
)

;; Update platform fee rate (owner only)
(define-public (update-platform-fee (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-rate u20) ERR-INVALID-AMOUNT) ;; Max 20% fee
    (var-set platform-fee-rate new-rate)
    (ok true)
  )
)

;; ===========================================
;; QUERY FUNCTIONS
;; ===========================================

;; Get dataset information
(define-read-only (get-dataset-info (dataset-id uint))
  (map-get? datasets { dataset-id: dataset-id })
)

;; Get user reputation
(define-read-only (get-user-reputation (user principal))
  (map-get? user-reputation { user: user })
)

;; Get reward information for dataset
(define-read-only (get-dataset-reward (dataset-id uint))
  (map-get? dataset-rewards { dataset-id: dataset-id })
)

;; Get validator information
(define-read-only (get-validator-info (validator principal))
  (map-get? registered-validators { validator: validator })
)

;; Get platform statistics
(define-read-only (get-platform-stats (stat-type (string-ascii 20)))
  (map-get? platform-stats { stat-type: stat-type })
)

;; Get next dataset ID
(define-read-only (get-next-dataset-id)
  (var-get next-dataset-id)
)

;; Get total reward pool
(define-read-only (get-total-reward-pool)
  (var-get total-reward-pool)
)

;; Get user stake for specific dataset
(define-read-only (get-user-stake (user principal) (dataset-id uint))
  (map-get? user-stakes { user: user, dataset-id: dataset-id })
)

;; Get quality vote details
(define-read-only (get-quality-vote (voter principal) (dataset-id uint))
  (map-get? quality-votes { voter: voter, dataset-id: dataset-id })
)

;; Check if user can vote on dataset
(define-read-only (can-vote-on-dataset (voter principal) (dataset-id uint))
  (let (
    (dataset-info (map-get? datasets { dataset-id: dataset-id }))
    (validator-info (map-get? registered-validators { validator: voter }))
    (existing-vote (map-get? quality-votes { voter: voter, dataset-id: dataset-id }))
  )
    (and 
      (is-some dataset-info)
      (is-some validator-info)
      (is-none existing-vote)
      (get active (unwrap-panic dataset-info))
      (get active (unwrap-panic validator-info))
      (< stacks-block-height (get voting-end-block (unwrap-panic dataset-info)))
    )
  )
)

