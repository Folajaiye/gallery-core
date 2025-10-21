

# **Digital Art Gallery - NFT Exhibition & Sales Platform**

The **Digital Art Gallery** is a blockchain-based platform that enables artists to **exhibit, sell, and monetize digital artwork** using NFTs. It provides a transparent and secure environment where collectors can purchase art directly from creators, with automated commission tracking and escrow-protected transactions.

## **Features**

* **Artwork Exhibition**: Artists can list and showcase verified NFTs for sale.
* **Secure NFT Sales**: Collectors can purchase listed artworks, with automatic commission deductions.
* **Offer System**: Collectors may place time-limited purchase offers on available artworks.
* **Escrow Protection**: Funds from offers are held securely until acceptance or expiration.
* **Artist Metrics Tracking**: Records total sales, active exhibitions, and earnings for each artist.
* **Commission Management**: Gallery curator can adjust commission rates and monitor total volume.
* **Transparent On-Chain Records**: Every artwork, sale, and offer is publicly verifiable on the blockchain.

## **Technical Overview**

* Built on the **Stacks blockchain** using **Clarity smart contracts** for secure and transparent transactions.
* Integrates an **NFT interface trait** that ensures ownership verification and token transfer compliance.
* Employs **strict validation** to prevent invalid listings, duplicate records, or self-purchases.
* Includes **dynamic commission calculation** and **total gallery volume tracking** for performance insights.

## **Use Cases**

* **Artists**: Showcase and sell digital artwork securely with automated payment distribution.
* **Collectors**: Discover, purchase, or bid on verified NFT artworks.
* **Curators**: Manage exhibitions, commissions, and overall gallery performance transparently.

## **Smart Contract Functions**

* `exhibit-artwork`: List a new NFT artwork for exhibition.
* `purchase-artwork`: Purchase an artwork at the listed price.
* `place-purchase-offer`: Submit a bid or offer with an expiration block.
* `accept-purchase-offer`: Accept a pending offer from a collector.
* `withdraw-artwork`: Remove artwork from active exhibition.
* `update-commission-rate`: Adjust the gallery’s commission percentage.

## **Read-Only Functions**

* `get-artwork-details` – View details of an artwork.
* `get-purchase-offer` – Retrieve active purchase offers.
* `get-artist-performance` – Check artist’s sales metrics.
* `get-gallery-volume` – View total transaction volume.
* `calculate-commission` – Estimate commission and payout for any price.

