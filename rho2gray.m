function gray_img = rho2gray(rho, rho_min, rho_max)

    logrho = log10(rho);
    logmin = log10(rho_min);
    logmax = log10(rho_max);

    gray = 255 * (logrho - logmin) / (logmax - logmin);
    gray = min(max(gray, 0), 255);

    gray_img = uint8(round(gray));
end
