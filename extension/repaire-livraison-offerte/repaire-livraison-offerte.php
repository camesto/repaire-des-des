<?php
/**
 * Plugin Name: Repaire – Livraison offerte
 * Description: Bandeau du panier et de la commande : « Plus que X € pour la livraison offerte ». Le seuil vient du mode « Livraison gratuite ».
 * Version: 1.0.0
 * Requires Plugins: woocommerce
 */
defined( 'ABSPATH' ) || exit;

// Seuil du mode « Livraison gratuite » actif (50 € chez nous), 0 s'il n'y en a pas.
function rlo_seuil() {
	foreach ( WC_Shipping_Zones::get_zones() as $zone ) {
		foreach ( $zone['shipping_methods'] as $m ) {
			if ( 'free_shipping' === $m->id && 'yes' === $m->enabled && in_array( $m->requires, array( 'min_amount', 'either' ), true ) ) {
				return (float) $m->min_amount;
			}
		}
	}
	return 0;
}

// Emplacement du bandeau, au-dessus des blocs Panier et Commande.
function rlo_bandeau( $html ) {
	$seuil = rlo_seuil();
	$style = 'margin:0 0 1em;padding:.8em 1.2em;border-left:4px solid var(--wp--preset--color--accent-1);background:var(--wp--preset--color--accent-2);border-radius:8px';
	return $seuil ? '<p class="rlo-bandeau" hidden data-seuil="' . esc_attr( $seuil ) . '" style="' . $style . '" aria-live="polite"></p>' . $html : $html;
}
add_filter( 'render_block_woocommerce/cart', 'rlo_bandeau' );
add_filter( 'render_block_woocommerce/checkout', 'rlo_bandeau' );

// Texte calculé depuis le panier de la Store API et mis à jour à chaque changement du panier.
add_action( 'wp_footer', function () {
	if ( is_cart() || is_checkout() ) : ?>
	<script>
	( function () {
		const p = document.querySelector( '.rlo-bandeau' ), d = window.wp && wp.data;
		if ( ! p || ! d ) return;
		const maj = () => {
			const s = d.select( 'wc/store/cart' ), t = s && s.hasFinishedResolution( 'getCartData' ) && s.getCartTotals();
			if ( ! t ) return; const u = Math.pow( 10, t.currency_minor_unit || 2 );
			const total = ( +t.total_items + +t.total_items_tax - +t.total_discount - +t.total_discount_tax ) / u, reste = p.dataset.seuil - total;
			p.hidden = total <= 0;
			p.textContent = reste > 0 ? 'Plus que ' + reste.toLocaleString( 'fr-FR', { style: 'currency', currency: 'EUR' } ) + ' pour la livraison offerte 🎲' : 'Bonne nouvelle : ta livraison est offerte ! 🎉';
		};
		d.subscribe( maj ); maj();
	} )();
	</script>
	<?php endif;
}, 100 ); // après les scripts de WordPress (wp.data)
