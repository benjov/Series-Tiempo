# -----------------------------------------------------------------------------
# ATRIBUCIÓN: estas funciones (arroots, maroots y plot.armaroots) están tomadas
# del código que Rob J. Hyndman publicó en su blog Hyndsight, en la entrada
# "Plotting the characteristic roots for ARIMA models"
# (https://robjhyndman.com/hyndsight/arma-roots/), y que es también la base de
# la función plot.Arima del paquete forecast. Se reproducen aquí, con
# comentarios traducidos al español, únicamente con fines didácticos.
# -----------------------------------------------------------------------------
# Compute MA roots 
maroots <- function(object)
{
  if(!inherits(object, "Arima"))
    stop("object must be of class Arima")
    parvec <- object$model$theta
    if(length(parvec) > 0)
      {
      last.nonzero <- max(which(abs(parvec) > 1e-08))
      if (last.nonzero > 0)
      return(structure(list(roots = polyroot(c(1, parvec[1:last.nonzero])),
                            type = "MA"), 
                            class = 'armaroots'))
      }
    return(structure(list(roots = numeric(0), 
                          type = "MA"),
                          class = 'armaroots'))
}

#
