package modelo.filtro;
import java.io.IOException;

import jakarta.servlet.*;
import jakarta.servlet.http.*;
import jakarta.inject.Inject;

import modelo.jbs.Identificado;

public class FiltroAcceso implements Filter {
	FilterConfig config = null;
	ServletContext servletContext = null;

	@Inject
	private Identificado oIdentificado;

	public void init(FilterConfig filterConfig) throws ServletException{
		config = filterConfig;
		servletContext = config.getServletContext();
	}
	
	public void doFilter(ServletRequest request, ServletResponse response, FilterChain chain)
	throws IOException, ServletException{
		HttpServletResponse httpResponse = (HttpServletResponse)response;
		/*obtener objeto de sesión*/
		if (oIdentificado == null || !oIdentificado.isIdentificado()){
			httpResponse.sendRedirect("../index.xhtml");
		}else{
			chain.doFilter(request, response);
		}
	}

	public void destroy() {
	}


}
