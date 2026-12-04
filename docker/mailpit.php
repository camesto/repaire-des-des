<?php
/**
 * Plugin Name: Mailpit (Docker)
 * Description: Dans Docker, envoie les e-mails de WordPress à Mailpit, visibles sur http://localhost:8025.
 */
add_action( 'phpmailer_init', function ( $mail ) {
	$mail->isSMTP();
	$mail->Host        = 'mailpit';
	$mail->Port        = 1025;
	$mail->SMTPAuth    = false;
	$mail->SMTPAutoTLS = false;
} );
